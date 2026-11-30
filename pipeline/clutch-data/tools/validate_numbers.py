"""Every number in a catalogue record must appear in its source text.

Catches numbers an LLM invented (or a typo). Numbers a person checked by hand
that the source writes differently (e.g. "4 points = ₹1" → 0.25 per point) go
in catalogue/reviewed_numbers.json as "<record id>": ["<json path>", ...].

    python tools/validate_numbers.py catalogue/cards/x.json [catalogue/offers/y.json ...]

Source text comes from snapshots/ (written by the crawler) for every source URL
the record cites.
"""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Keys whose numbers are identifiers or our own mappings, not bank facts.
SKIP_KEYS = {"source", "id", "cap_id", "reward_excluded_mcc", "milestone_excluded_mcc",
             "mccs", "networks", "days_of_week", "count", "period", "per"}


def numbers(record, path=""):
    """(json path, value) for every number in the record that must be sourced."""
    if isinstance(record, dict):
        for k, v in record.items():
            if k not in SKIP_KEYS:
                yield from numbers(v, f"{path}.{k}" if path else k)
    elif isinstance(record, list):
        for i, v in enumerate(record):
            yield from numbers(v, f"{path}[{i}]")
    elif isinstance(record, (int, float)) and not isinstance(record, bool):
        yield path, record


def source_urls(record):
    urls = []
    if isinstance(record, dict):
        s = record.get("source")
        if isinstance(s, dict) and "url" in s:
            urls.append(s["url"])
        for v in record.values():
            urls += source_urls(v)
    elif isinstance(record, list):
        for v in record:
            urls += source_urls(v)
    return urls


_LAKH = re.compile(r"(\d+(?:\.\d+)?)\s*(lakhs?|lacs?|l\b|crores?|cr\b)")


def normalise(text):
    """Lower-case; drop thousands separators; spell out lakh/crore as digits."""
    t = text.lower()
    t = re.sub(r"(?<=\d),(?=\d)", "", t)

    def expand(m):
        n = float(m.group(1)) * (10_000_000 if m.group(2).startswith("cr") else 100_000)
        return f"{m.group(0)} {int(n) if n == int(n) else n}"

    return _LAKH.sub(expand, t)


def forms(v):
    """Ways a bank may write v: 1000 → '1000'; 3.5 → '3.5', '3.50'; 0.25 → '0.25', '.25'."""
    if float(v) == int(v):
        return {str(int(v))}
    s = f"{v:.4f}".rstrip("0")
    out = {s, f"{v:.2f}"}
    if s.startswith("0."):
        out.add(s[1:])
    return out


def found(v, text):
    return any(
        re.search(rf"(?<![\d.]){re.escape(f)}0*(?![\d])", text) for f in forms(v)
    )


def check(record, texts, reviewed=()):
    """Unmatched (path, value) pairs."""
    text = normalise("\n".join(texts))
    return [(p, v) for p, v in numbers(record) if p not in reviewed and not found(v, text)]


def snapshot_text(url):
    state = json.loads((ROOT / "snapshots/state.json").read_text())
    entry = state.get(url)
    if not entry or "file" not in entry:
        return None
    return (ROOT / "snapshots" / entry["file"]).read_text(encoding="utf-8")


def main(paths):
    reviewed_path = ROOT / "catalogue/reviewed_numbers.json"
    reviewed = json.loads(reviewed_path.read_text()) if reviewed_path.exists() else {}
    bad = 0
    for p in paths:
        rec = json.loads(pathlib.Path(p).read_text(encoding="utf-8"))
        urls = sorted(set(source_urls(rec)))
        texts = [t for t in map(snapshot_text, urls) if t]
        if len(texts) < len(urls):
            missing = [u for u in urls if not snapshot_text(u)]
            print(f"{p}: no snapshot for {missing}; run the crawler first")
            bad += 1
            continue
        for path, v in check(rec, texts, set(reviewed.get(rec.get("id"), []))):
            print(f"{p}: {path} = {v} not found in its sources")
            bad += 1
    print("OK" if not bad else f"{bad} problem(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
