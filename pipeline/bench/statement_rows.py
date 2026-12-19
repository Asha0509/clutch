"""Any-bank account statement rows, proved by the running balance (no per-bank layout).

A row = a line that starts with (an optional serial and) a date and ends with an amount and a balance;
the lines after it without a date are the rest of its description. Each row's amount is a withdrawal or a
deposit: whichever makes  previous balance ± amount = this balance. Rows where neither works are reported.

    ~/clutch-bench/.venv/bin/python pipeline/bench/statement_rows.py <statement.pdf> [--masked]
"""

import re
import sys

from pypdf import PdfReader

DATE = r"(\d{1,2}[ -/](?:[A-Za-z]{3}|\d{1,2})[ -/]\d{2,4})"
AMT = r"(\d{1,3}(?:,\d{2,3})*\.\d{2})"
ROW = re.compile(rf"^\s*(?:\d+\s+)?{DATE}\s+(.*?)\s+{AMT}\s+{AMT}\s*(?:Cr|Dr)?\s*$")
OPEN = re.compile(rf"opening balance.*?{AMT}\s*$", re.I)


def paise(s: str) -> int:
    return round(float(s.replace(",", "")) * 100)


def rows(text: str) -> tuple[int | None, list[dict]]:
    opening, out = None, []
    for line in text.splitlines():
        if opening is None and (m := OPEN.search(line)):
            opening = paise(m.group(1))
            continue
        if m := ROW.match(line):
            out.append({"date": m.group(1), "desc": m.group(2), "amount": paise(m.group(3)),
                        "balance": paise(m.group(4))})
        elif out and line.strip() and not re.search(r"\d{2}:\d{2}|page \d|statement|balance", line, re.I) \
                and len(line.strip().split()) <= 4 and line.startswith(" " * 10):
            out[-1]["desc"] += " " + line.strip()  # wrapped description
    prev = opening
    for r in out:
        if prev is None:
            r["dir"] = "?"
        elif prev - r["amount"] == r["balance"]:
            r["dir"] = "out"
        elif prev + r["amount"] == r["balance"]:
            r["dir"] = "in"
        else:
            r["dir"] = "MISMATCH"
        prev = r["balance"]
    return opening, out


def main() -> None:
    text = "\n".join(p.extract_text(extraction_mode="layout") or "" for p in PdfReader(sys.argv[1]).pages)
    opening, rs = rows(text)
    mask = (lambda s: re.sub(r"\d", "9", s)) if "--masked" in sys.argv else str
    for r in rs:
        print(f"{r['dir']:8} {mask(r['desc'])[:70]}")
    bad = sum(r["dir"] in ("?", "MISMATCH") for r in rs)
    print(f"\n{len(rs)} rows, opening balance {'found' if opening is not None else 'MISSING'}, "
          f"{len(rs) - bad} proved by the balance, {bad} not")


if __name__ == "__main__":
    main()
