# /// script
# requires-python = ">=3.11"
# dependencies = ["cryptography==50.0.2", "jsonschema==4.26.0"]
# ///
"""Sign the card data so phones accept it. This is the approval step: 0.2.0+ only
reads catalogue.signed.json, and only with a signature from the offline key.

    uv run --script pipeline/sign_catalogue.py                    # what would change on phones
    uv run --script pipeline/sign_catalogue.py --approve <code>   # sign exactly that
    uv run --script pipeline/sign_catalogue.py --seed <file>      # copy the signed data into the app
    uv run --script pipeline/sign_catalogue.py --new-key          # once: make the key

Lives here and not in clutch-data on purpose: that repo is public and written to by
robots, so its files are only read as data. Never import or run code from it here.

The key is outside every repo, in ~/.clutch/catalogue.key. Never commit, upload or
send it. Lost = phones keep their last card data until they install a new app.
"""

import argparse
import base64
import datetime as dt
import hashlib
import json
import os
import pathlib
import re
import sys

import jsonschema
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCHEMA = ROOT / "packages/clutch_engine/schema/catalogue.schema.json"
APP = ROOT / "app/lib/data/catalogue_store.dart"
KEY = pathlib.Path.home() / ".clutch/catalogue.key"


def app_key():
    """The public key phones trust."""
    return re.search(r"cataloguePublicKey = '([^']+)'", APP.read_text(encoding="utf-8"))[1]


def public(key):
    return base64.b64encode(key.public_key().public_bytes_raw()).decode()


def seal(text, key):
    sig = base64.b64encode(key.sign(text.encode("utf-8"))).decode()
    return json.dumps({"sig": sig, "catalogue": text}, ensure_ascii=False)


def unseal(sealed, public_key):
    """The text of a signed file. Raises InvalidSignature if it isn't ours."""
    j = json.loads(sealed)
    pub = Ed25519PublicKey.from_public_bytes(base64.b64decode(public_key))
    pub.verify(base64.b64decode(j["sig"]), j["catalogue"].encode("utf-8"))
    return j["catalogue"]


def show(x):
    """One printable line: the text comes from a public repo."""
    s = json.dumps(x, ensure_ascii=False)
    return "".join(c if c.isprintable() else "?" for c in s)


def by_id(xs):
    return {(x["id"], x.get("effective_from")): x for x in xs}


def has_ids(xs):
    return isinstance(xs, list) and bool(xs) and all(isinstance(x, dict) and "id" in x for x in xs)


def differences(a, b, at=""):
    """What phones would see change: one line each, old and new value."""
    if a == b:
        return []
    if isinstance(a, dict) and isinstance(b, dict):
        skip = {"version", "generated_at"} if not at else set()
        out = []
        for k in sorted((a.keys() | b.keys()) - skip):
            out += differences(a.get(k), b.get(k), f"{at} {show(k)[1:-1]}".strip())
        return out
    if (has_ids(a) or not a) and (has_ids(b) or not b) and (a or b):
        x, y = by_id(a or []), by_id(b or [])
        out = []
        for k in sorted(x.keys() | y.keys(), key=str):
            name = f"{at} {show(k[0])[1:-1]}" + (f" (from {show(k[1])[1:-1]})" if k[1] else "")
            if k not in x:
                out.append(f"{name}: NEW {show(y[k])}")
            elif k not in y:
                out.append(f"{name}: REMOVED")
            else:
                out += differences(x[k], y[k], name)
        return out
    return [f"{at}: {show(a)} -> {show(b)}"]


def problems(cat, now):
    schema = json.loads(SCHEMA.read_text(encoding="utf-8"))
    v = jsonschema.Draft202012Validator(schema, format_checker=jsonschema.FormatChecker())
    errs = [f"{'/'.join(map(str, e.absolute_path))}: {show(e.message)}" for e in v.iter_errors(cat)]
    if errs:
        return errs
    # Two records with one id, at any depth (caps, milestones, benefits too): the list of
    # changes would show only one of them, while phones use both (audit run-2).
    def twice(x, at):
        if isinstance(x, dict):
            for k, v in x.items():
                twice(v, f"{at}/{k}" if at else k)
        elif isinstance(x, list):
            if has_ids(x) and len(by_id(x)) != len(x):
                errs.append(f"{show(at)[1:-1]}: an id is used twice")
            for i, v in enumerate(x):
                twice(v, f"{at}/{v['id'] if isinstance(v, dict) and 'id' in v else i}")

    twice(cat, "")
    made = dt.datetime.fromisoformat(cat["generated_at"].replace("Z", "+00:00"))
    if made > now + dt.timedelta(days=1):
        # Phones refuse anything older than what they have.
        errs.append(f"generated_at is in the future: {made}")
    return errs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", type=pathlib.Path, default=ROOT.parent / "clutch-data")
    ap.add_argument("--approve", metavar="CODE")
    ap.add_argument("--seed", type=pathlib.Path, metavar="FILE")
    ap.add_argument("--new-key", action="store_true")
    a = ap.parse_args()
    if a.new_key:
        KEY.parent.mkdir(mode=0o700, exist_ok=True)
        # O_EXCL: never overwrite a key phones already trust.
        fd = os.open(KEY, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        key = Ed25519PrivateKey.generate()
        with os.fdopen(fd, "w") as f:
            f.write(base64.b64encode(key.private_bytes_raw()).decode() + "\n")
        print("public key for the app:", public(key))
        return
    signed = a.data / "catalogue.signed.json"
    try:
        old_text = unseal(signed.read_text(encoding="utf-8"), app_key()) if signed.exists() else "{}"
    except InvalidSignature:
        sys.exit("STOP: catalogue.signed.json was not signed with our key. Someone changed it.")
    if a.seed:
        if old_text == "{}":
            sys.exit("nothing signed yet")
        a.seed.write_text(old_text, encoding="utf-8")
        print("seed:", json.loads(old_text)["version"])
        return
    text = (a.data / "catalogue.json").read_text(encoding="utf-8")
    # NaN/Infinity: Python reads them, phones (Dart) refuse the whole file.
    strict = dict(parse_constant=lambda c: sys.exit(f"ERROR: {c} in the catalogue"))
    old, new = json.loads(old_text, **strict), json.loads(text, **strict)
    errs = problems(new, dt.datetime.now(dt.timezone.utc))
    if errs:
        sys.exit("\n".join(["ERROR: not signing a broken catalogue", *errs]))
    print(f"{show(old.get('version', 'nothing signed yet'))} -> {show(new['version'])}")
    print("\n".join(differences(old, new) or ["no change in the data"]))
    code = hashlib.sha256(text.encode("utf-8")).hexdigest()[:12]
    if not a.approve:
        print(f"\nNot signed. To send exactly this to phones: --approve {code}")
        return
    if a.approve != code:
        sys.exit(f"STOP: the data changed since you looked (now {code}). Read the list above again.")
    key = Ed25519PrivateKey.from_private_bytes(base64.b64decode(KEY.read_text()))
    if public(key) != app_key():
        sys.exit("STOP: this key is not the one phones trust.")
    signed.write_text(seal(text, key), encoding="utf-8")
    print("signed:", signed.name, "· commit and push it")


if __name__ == "__main__":
    main()
