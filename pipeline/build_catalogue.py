"""Assemble and validate catalogue.json from pipeline/catalogue/.

    python3 pipeline/build_catalogue.py                 # build to pipeline/build/catalogue.json
    python3 pipeline/build_catalogue.py --seed          # also copy to the app's seed catalogue
    python3 pipeline/build_catalogue.py --check-card pipeline/catalogue/cards/x.json

Inputs (all hand-entered or extracted, every fact with a source):
    catalogue/cards/*.json          one card each
    catalogue/offers/*.json         one offer each
    catalogue/merchants.json        [{id, names, upi_handles, mcc, category}]
    catalogue/mcc_categories.json   {"5411": "grocery", ...}
    catalogue/upi_credit_blocked.json  {"mccs": [...], "source": {...}}
    catalogue/changes.json          [announced changes]
"""

import argparse
import datetime as dt
import glob
import json
import pathlib
import shutil
import sys

import jsonschema

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCHEMA = ROOT / "packages/clutch_engine/schema/catalogue.schema.json"
SRC = ROOT / "pipeline/catalogue"
OUT = ROOT / "pipeline/build/catalogue.json"
SEED = ROOT / "app/lib/data/seed/catalogue.json"


def load(p, default=None):
    p = pathlib.Path(p)
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else default


def sanity(cat):
    """Bounds the schema can't express. Returns a list of problems."""
    errs = []
    merchant_ids = {m["id"] for m in cat.get("merchants", [])}
    for c in cat["cards"]:
        cid = c["id"]
        cap_ids = {x["id"] for x in c.get("caps", [])}
        for i, r in enumerate(c["earn"]):
            rate = r.get("rate_pct")
            if rate is not None and not 0 <= rate <= 20:
                errs.append(f"{cid}: earn[{i}] rate {rate}% outside 0–20%")
            if r.get("cap_id") and r["cap_id"] not in cap_ids:
                errs.append(f"{cid}: earn[{i}] cap_id {r['cap_id']} not in caps")
            for m in r["match"].get("merchants", []):
                if merchant_ids and m not in merchant_ids:
                    errs.append(f"{cid}: earn[{i}] merchant '{m}' not in merchants.json")
        if not any(r["match"].get("default") for r in c["earn"]):
            errs.append(f"{cid}: no default earn rule")
        for x in c.get("caps", []):
            if x.get("limit_inr") is not None and x["limit_inr"] <= 0:
                errs.append(f"{cid}: cap {x['id']} must be > 0")
            if x.get("limit_inr") is None and x.get("limit_points") is None:
                errs.append(f"{cid}: cap {x['id']} has no limit")
        pts = any(r.get("points") is not None for r in c["earn"])
        if pts and not c.get("point_value_inr"):
            errs.append(f"{cid}: points card without point_value_inr")
    for o in cat.get("offers", []):
        if o["valid"]["to"] < o["valid"]["from"]:
            errs.append(f"{o['id']}: valid.to before valid.from")
        if merchant_ids and o["merchant"] not in merchant_ids:
            errs.append(f"{o['id']}: merchant '{o['merchant']}' not in merchants.json")
    ids = [c["id"] for c in cat["cards"]]
    if len(ids) != len(set(ids)):
        errs.append("duplicate card ids")
    return errs


def validate(cat):
    schema = json.loads(SCHEMA.read_text(encoding="utf-8"))
    v = jsonschema.Draft202012Validator(schema, format_checker=jsonschema.FormatChecker())
    errs = [f"{'/'.join(map(str, e.absolute_path))}: {e.message}" for e in v.iter_errors(cat)]
    return errs + (sanity(cat) if not errs else [])


def build():
    today = dt.date.today()
    prev = load(OUT, {})
    n = 1
    if prev.get("version", "").startswith(today.strftime("%Y.%m.%d")):
        n = int(prev["version"].split("-")[1]) + 1
    return {
        "version": f"{today:%Y.%m.%d}-{n}",
        "generated_at": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "mcc_categories": load(SRC / "mcc_categories.json", {}),
        **({"upi_credit_blocked": b} if (b := load(SRC / "upi_credit_blocked.json")) else {}),
        "merchants": load(SRC / "merchants.json", []),
        "cards": [load(p) for p in sorted(glob.glob(str(SRC / "cards/*.json")))],
        "offers": [load(p) for p in sorted(glob.glob(str(SRC / "offers/*.json")))],
        "changes": load(SRC / "changes.json", []),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check-card")
    ap.add_argument("--seed", action="store_true")
    a = ap.parse_args()
    if a.check_card:
        cat = {"version": "2000.01.01-1", "generated_at": "2000-01-01T00:00:00Z",
               "cards": [load(a.check_card)]}
        errs = validate(cat)
    else:
        cat = build()
        errs = validate(cat)
        if not errs:
            OUT.parent.mkdir(parents=True, exist_ok=True)
            OUT.write_text(json.dumps(cat, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
            if a.seed:
                SEED.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(OUT, SEED)
            print(f"OK {cat['version']}: {len(cat['cards'])} cards, {len(cat['offers'])} offers")
    for e in errs:
        print("ERROR", e)
    if a.check_card and not errs:
        print("OK", a.check_card)
    sys.exit(1 if errs else 0)


if __name__ == "__main__":
    main()
