"""Every number in a catalogue record must appear in its source text.

Our own copy of clutch-data/tools/validate_numbers.py (2026-12-09): clutch-data is public and
written to by robots, so nothing here imports or runs code from it (audit run-2). Keep the two in step.
"""

import json
import pathlib
import re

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
        for extra in record.get("sources") or []:
            if isinstance(extra, dict) and "url" in extra:
                urls.append(extra["url"])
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
        # Not preceded by a digit or by "digit." (so 5 doesn't match 0.5 or 15),
        # but "rs.150000" is fine.
        re.search(rf"(?<!\d)(?<!\d\.){re.escape(f)}0*(?![\d])", text) for f in forms(v)
    )


def check(record, texts, reviewed=()):
    """Unmatched (path, value) pairs."""
    text = normalise("\n".join(texts))
    return [(p, v) for p, v in numbers(record) if p not in reviewed and not found(v, text)]


def snapshot_text(data: pathlib.Path, url: str):
    """Text the crawler saved for url, only from files inside data/snapshots."""
    state = json.loads((data / "snapshots/state.json").read_text())
    entry = state.get(url)
    if not isinstance(entry, dict) or not isinstance(entry.get("file"), str):
        return None
    root = (data / "snapshots").resolve()
    path = (root / entry["file"]).resolve()
    if not path.is_relative_to(root) or not path.is_file():
        return None
    return path.read_text(encoding="utf-8")
