"""Shared scoring: accuracy per set and per type, plus the confusions, written to ~/clutch-bench/results/."""

import re
from collections import Counter, defaultdict

from data import BENCH


def same_amount(a: str, b: str) -> bool:
    n = lambda s: re.sub(r"[^\d.]", "", s or "").rstrip("0").rstrip(".")
    return n(a) == n(b)


def report(model: str, results: dict[str, list[tuple[dict, str, str]]], secs: float) -> str:
    """results[set] = [(row, predicted type, predicted amount)]."""
    lines = [f"## {model}", f"Time per message: {secs * 1000:.0f} ms", ""]
    for name, rows in results.items():
        ok = sum(r["type"] == t for r, t, _ in rows)
        amt = [(r, a) for r, t, a in rows if r["amount"]]
        amt_ok = sum(same_amount(r["amount"], a) for r, a in amt)
        lines.append(f"**{name}**: type {ok}/{len(rows)} ({100 * ok / max(1, len(rows)):.0f}%)"
                     + (f", amount {amt_ok}/{len(amt)}" if amt and any(a for _, a in amt) else ""))
        per = defaultdict(Counter)
        for r, t, _ in rows:
            per[r["type"]][t] += 1
        for typ, c in sorted(per.items()):
            wrong = ", ".join(f"{k} {v}" for k, v in c.most_common() if k != typ)
            lines.append(f"  {typ}: {c[typ]}/{sum(c.values())}" + (f" (as {wrong})" if wrong else ""))
        lines.append("")
    text = "\n".join(lines)
    out = BENCH / "results"
    out.mkdir(exist_ok=True)
    (out / f"{model.replace(':', '_').replace('/', '_')}.md").write_text(text)
    return text
