"""The bench's test sets, all as {"text", "type", "amount"} (amount "" = not scored).

handwritten  pipeline/bench/handwritten.jsonl (many banks, every type incl. the tricky ones)
kotak        real Kotak mails in ~/clutch-bench/real/mail, labelled in labels_mail.json (this computer only)
fixtures     SMS from the engine's test fixtures that carry an expected kind (team samples + constructed)
train        ~/clutch-bench/train.jsonl, written by teach.py
"""

import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
BENCH = Path.home() / "clutch-bench"
FIXTURES = HERE.parents[1] / "packages/clutch_engine/test/fixtures/sms"
KIND = {"cardSpend": "payment", "upiDebit": "payment", "upiCredit": "money_in", "cardRefund": "refund",
        "paymentReceived": "card_bill", "mandateDebit": "autopay", "mandate": "notice",
        "statement": "notice", "dueReminder": "notice", "none": "notice"}


def clean(text: str, limit: int = 900) -> str:
    text = re.sub(r"[​-‏͏­﻿]", "", text)
    lines = [re.sub(r"\s+", " ", l).strip() for l in text.splitlines()]
    return "\n".join(l for l in lines if re.search(r"\w", l))[:limit]


def jsonl(p: Path) -> list[dict]:
    return [json.loads(l) for l in p.read_text().splitlines() if l.strip()] if p.exists() else []


def handwritten() -> list[dict]:
    return jsonl(HERE / "handwritten.jsonl")


def kotak() -> list[dict]:
    labels = json.loads((BENCH / "labels_mail.json").read_text())
    out = []
    for name, lab in labels.items():
        raw = (BENCH / "real/mail" / name).read_text().splitlines()
        subject = raw[1].removeprefix("Subject: ")
        out.append({"text": clean(f"{subject}\n" + "\n".join(raw[4:])), "type": lab["type"], "amount": ""})
    return out


def fixtures(real: bool | None = None) -> list[dict]:
    """real=True: only files marked REAL (the team's own SMS); False: only constructed/synthetic."""
    out = []
    for f in sorted(FIXTURES.glob("*.txt")):
        if real is not None and ("# REAL" in f.read_text()[:40]) != real:
            continue
        for block in f.read_text().split("\n---"):
            sms = re.search(r"^sms: (.*)$", block, re.M)
            exp = re.search(r"^expect: (?:kind=)?(\w+)", block, re.M)
            if sms and exp and exp.group(1) in KIND:
                amt = re.search(r"amount=([\d.]+)", block)
                out.append({"text": sms.group(1), "type": KIND[exp.group(1)],
                            "amount": amt.group(1) if amt else ""})
    return out


def train() -> list[dict]:
    return jsonl(BENCH / "train.jsonl")


def row_text(desc: str, out: bool) -> str:
    return f"Statement row, {'withdrawal' if out else 'deposit'}: {desc}"


def statement() -> list[dict]:
    """The sample account statement's rows (docs/ACFrOg*.pdf), direction proved by the balance."""
    from pypdf import PdfReader
    from statement_rows import rows
    pdf = next((HERE.parents[1] / "docs").glob("ACFrOg*.pdf"), None)
    labels = BENCH / "labels_statement.json"
    if not pdf or not labels.exists():
        return []
    _, rs = rows("\n".join(p.extract_text(extraction_mode="layout") or "" for p in PdfReader(pdf).pages))
    return [{"text": row_text(r["desc"], r["dir"] == "out"), "type": t, "amount": ""}
            for r, t in zip(rs, json.loads(labels.read_text()))]


SETS = {"handwritten": handwritten, "kotak": kotak, "team_sms": lambda: fixtures(True),
        "constructed_sms": lambda: fixtures(False), "statement": statement}

if __name__ == "__main__":
    from collections import Counter
    for name, load in {**SETS, "train": train}.items():
        rows = load()
        print(f"{name}: {len(rows)}", dict(Counter(r["type"] for r in rows)))


_MONEY = re.compile(r"(?:rs\.?|inr|₹|re\.)\s?\d|\b(?:debit|credit|refund|revers|declin|fail|emi|mandate|autopay|"
                    r"standing instruction|cashback|discount|paid|spent|sent|received)", re.I)


def focus(text: str) -> str:
    """B step: the first line (an email's subject) plus the sentences that carry money or a money word.
    Drops footers and boilerplate so the event isn't buried. Short SMS pass through unchanged."""
    if len(text) < 300:
        return text
    lines = text.splitlines()
    sentences = re.split(r"(?<=[.!?])\s+(?=[A-Z])", " ".join(lines[1:]))  # banks break sentences across lines
    keep = [s for s in sentences if _MONEY.search(s)
            and not re.search(r"call|click|visit|do not share|fraud|recipient|disclaimer|confidential", s, re.I)]
    return "\n".join([lines[0], *keep[:4]])
