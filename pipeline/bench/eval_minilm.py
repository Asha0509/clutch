"""Option D: a small transformer (MiniLM-L6, ~22M parameters) fine-tuned for
   1. the event type, and
   2. which amount in the message is the event's amount (each candidate amount is marked and judged in context).

    ~/clutch-bench/.venv/bin/python pipeline/bench/eval_minilm.py [--epochs 3]
Saves the models to ~/clutch-bench/minilm-{type,amount}.
"""

import argparse
import random
import re
import time

import torch
from transformers import AutoModelForSequenceClassification, AutoTokenizer

from data import BENCH, SETS, focus, jsonl, train
from score import report, same_amount
from types_ import TYPES

BASE = "sentence-transformers/all-MiniLM-L6-v2"
LABELS = list(TYPES)
CAND = re.compile(r"(?:rs\.?|inr|₹|re\.?)\s?(\d[\d,]*(?:\.\d+)?)|(?:with|of|for)\s(\d[\d,]*\.\d\d)\b", re.I)
torch.set_num_threads(12)


def candidates(text: str) -> list[tuple[str, str]]:
    """(amount, text with that amount marked) for every amount in the text."""
    out = []
    for m in CAND.finditer(text):
        g = 1 if m.group(1) else 2
        s, e = m.span(g)
        out.append((m.group(g), text[:s] + "[[" + text[s:e] + "]]" + text[e:]))
    return out


def fit(texts, labels, n_labels, epochs, out):
    tok = AutoTokenizer.from_pretrained(BASE)
    model = AutoModelForSequenceClassification.from_pretrained(BASE, num_labels=n_labels)
    opt = torch.optim.AdamW(model.parameters(), lr=5e-5)
    idx = list(range(len(texts)))
    model.train()
    for ep in range(epochs):
        random.Random(ep).shuffle(idx)
        t0, loss_sum = time.time(), 0.0
        for i in range(0, len(idx), 32):
            b = idx[i:i + 32]
            enc = tok([texts[j] for j in b], truncation=True, max_length=128, padding=True, return_tensors="pt")
            loss = model(**enc, labels=torch.tensor([labels[j] for j in b])).loss
            loss.backward()
            opt.step()
            opt.zero_grad()
            loss_sum += loss.item() * len(b)
        print(f"  {out.name} epoch {ep + 1}: loss {loss_sum / len(idx):.3f} ({time.time() - t0:.0f}s)", flush=True)
    model.eval()
    model.save_pretrained(out)
    tok.save_pretrained(out)
    return tok, model


@torch.no_grad()
def probs(tok, model, texts):
    out = []
    for i in range(0, len(texts), 64):
        enc = tok(texts[i:i + 64], truncation=True, max_length=128, padding=True, return_tensors="pt")
        out += model(**enc).logits.softmax(-1).tolist()
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--epochs", type=int, default=3)
    a = ap.parse_args()
    rows = jsonl(BENCH / "gen.jsonl") + train()

    tt, tm = fit([r["text"] for r in rows], [LABELS.index(r["type"]) for r in rows], len(LABELS),
                 a.epochs, BENCH / "minilm-type")
    pairs = [(marked, int(same_amount(amt, r["amount"])))
             for r in rows if r["amount"] for amt, marked in candidates(r["text"])]
    at, am = fit([p[0] for p in pairs], [p[1] for p in pairs], 2, a.epochs, BENCH / "minilm-amount")

    results, n, t0 = {}, 0, time.time()
    for name, load in SETS.items():
        test = load()
        texts = [focus(r["text"]) for r in test]
        types = [LABELS[max(range(len(p)), key=p.__getitem__)] for p in probs(tt, tm, texts)]
        amounts = []
        for text, typ in zip(texts, types):
            c = candidates(text)
            if typ == "notice" or not c:
                amounts.append("")
                continue
            ps = probs(at, am, [m for _, m in c])
            amounts.append(max(zip(ps, c), key=lambda x: x[0][1])[1][0])
        results[name] = list(zip(test, types, amounts))
        n += len(test)
    print(report("D minilm + focus", results, (time.time() - t0) / n))


if __name__ == "__main__":
    main()
