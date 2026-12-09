# /// script
# requires-python = ">=3.11"
# dependencies = ["jsonschema==4.26.0"]
# ///
"""Turn changed bank pages into catalogue updates with a local LLM, as a PR.

Runs on the founder's laptop (Ollama on the Windows host), never in CI:

    OLLAMA_HOST=http://<windows-ip>:11434 uv run --script pipeline/extract.py --data ../clutch-data

1. Reads clutch-data/snapshots/changed.json (written by the daily crawl).
2. For each catalogue record that cites a changed page, asks the model for the
   updated record (same JSON shape), given the old record and the new page text.
3. Validates: schema + sanity bounds, and every number must appear in the source.
4. Opens one pull request on clutch-data with a readable diff, e.g.
   "HDFC Millennia: 5% on Amazon … 5 → 3 [source]". A person reviews and merges.

clutch-data is only read as data here: its tools and schema are never imported or run
(the catalogue signing key lives on this machine). The schema comes from this repo.

Nothing here writes to main. A record that fails validation is left out of the
PR and listed for manual entry.
"""

import argparse
import datetime as dt
import json
import os
import pathlib
import subprocess
import sys
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
MODEL = os.environ.get("CLUTCH_MODEL", "qwen2.5:14b-instruct")
HOST = os.environ.get("OLLAMA_HOST", "http://localhost:11434")

PROMPT = """You update one credit-card catalogue record from the bank's own page.

Rules:
- Output ONLY the full updated record as JSON, same shape and keys as the old record.
- Change a value ONLY if the new page text states it. Copy numbers exactly as the page writes them
  (rupees as plain numbers, percent as percent). Never invent or estimate a number.
- If the page no longer states a fact, keep the old value.
- Keep every "source" url. Set every "verified_at" you checked to {today}.

Old record:
{record}

New text of the bank's page(s):
{text}
"""


def ollama(prompt, schema):
    body = json.dumps({
        "model": MODEL,
        "messages": [{"role": "user", "content": prompt}],
        "format": schema,
        "stream": False,
        "options": {"temperature": 0},
    }).encode()
    req = urllib.request.Request(f"{HOST}/api/chat", body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        return json.loads(json.loads(r.read())["message"]["content"])


def cited_urls(x):
    out = set()
    if isinstance(x, dict):
        s = x.get("source")
        if isinstance(s, dict) and "url" in s:
            out.add(s["url"])
        for v in x.values():
            out |= cited_urls(v)
    elif isinstance(x, list):
        for v in x:
            out |= cited_urls(v)
    return out


def diff(old, new, path=""):
    """Readable changes, ignoring verified_at dates."""
    out = []
    if isinstance(old, dict) and isinstance(new, dict):
        for k in sorted(set(old) | set(new)):
            if k == "verified_at":
                continue
            out += diff(old.get(k), new.get(k), f"{path}.{k}" if path else k)
    elif isinstance(old, list) and isinstance(new, list) and len(old) == len(new):
        for i, (a, b) in enumerate(zip(old, new)):
            label = a.get("label") if isinstance(a, dict) else None
            out += diff(a, b, f"{path}[{i}]" + (f" ({label})" if label else ""))
    elif old != new:
        out.append(f"{path}: {json.dumps(old, ensure_ascii=False)} → {json.dumps(new, ensure_ascii=False)}")
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", required=True, help="path to a clutch-data checkout")
    ap.add_argument("--dry-run", action="store_true", help="write files, no branch or PR")
    a = ap.parse_args()
    data = pathlib.Path(a.data).resolve()
    import jsonschema  # noqa: PLC0415 - only needed for a real run

    import catalogue_numbers as vn  # noqa: PLC0415 - our copy, never clutch-data's

    changed = set(json.loads((data / "snapshots/changed.json").read_text())["changed"])
    schema = json.loads((HERE.parent / "packages/clutch_engine/schema/catalogue.schema.json").read_text())
    today = dt.date.today().isoformat()
    updated, failed = [], []

    for path in sorted((data / "catalogue").glob("*/*.json")):
        if path.parent.name not in ("cards", "offers"):
            continue
        old = json.loads(path.read_text(encoding="utf-8"))
        urls = cited_urls(old)
        if not urls & changed:
            continue
        texts = [vn.snapshot_text(data, u) or "" for u in sorted(urls)]
        kind = "card" if path.parent.name == "cards" else "offer"
        record_schema = {**schema["$defs"][kind], "$defs": schema["$defs"]}
        try:
            new = ollama(
                PROMPT.format(today=today, record=json.dumps(old, ensure_ascii=False, indent=1),
                              text="\n\n---\n\n".join(texts)[:60000]),
                record_schema,
            )
        except Exception as e:
            failed.append((path.name, f"model: {e}"))
            continue
        if new.get("id") != old.get("id") or cited_urls(new) != urls:
            failed.append((path.name, "the model changed the id or a source link"))
            continue
        changes = diff(old, new)
        if not changes:
            continue
        try:
            jsonschema.validate(new, record_schema)
        except jsonschema.ValidationError as e:
            failed.append((path.name, f"schema: {e.message}"))
            continue
        bad = vn.check(new, texts)
        if bad:
            failed.append((path.name, f"numbers not in source: {bad}"))
            continue
        path.write_text(json.dumps(new, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        updated.append((path, old, changes))

    lines = []
    for path, old, changes in updated:
        name = f"{old.get('bank', '')} {old.get('name', old.get('title', ''))}".strip()
        src = old["source"]["url"]
        lines.append(f"### {name}  ([source]({src}))")
        # A code block: text from a page can't hide the lines after it.
        lines += ["````text", *[c.replace("`", "'") for c in changes], "````"]
    if failed:
        lines.append("\n### Needs manual entry")
        lines += ["````text", *[f"{n}: {why}".replace("`", "'") for n, why in failed], "````"]
    body = "\n".join(lines) or "No changes."
    print(body)
    if a.dry_run or not updated:
        return 0

    branch = f"extract/{today}"
    git = lambda *args: subprocess.run(["git", *args], cwd=data, check=True)  # noqa: E731
    git("checkout", "-B", branch)
    git("add", *[str(p) for p, _, _ in updated])
    git("commit", "-q", "-m", f"extract: {len(updated)} record(s) from {today} crawl")
    git("push", "-q", "-u", "origin", branch)
    subprocess.run(["gh", "pr", "create", "--title", f"Catalogue changes {today}",
                    "--body", body], cwd=data, check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
