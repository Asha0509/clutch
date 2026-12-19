"""Teacher: a big local model (Ollama, this computer only) writes labelled training messages.

It sees only the type descriptions below, never handwritten.jsonl (the test set).
Appends to ~/clutch-bench/train.jsonl; safe to stop and rerun.

    python3 pipeline/bench/teach.py [--model qwen3:8b] [--rounds 20]
"""

import argparse
import json
import os
import random
import subprocess
import urllib.request
from concurrent.futures import ThreadPoolExecutor
import sys
import time
from pathlib import Path

from types_ import TYPES

BANKS = ["HDFC Bank", "ICICI Bank", "SBI", "Axis Bank", "Kotak Mahindra Bank", "IDFC FIRST Bank",
         "YES Bank", "AU Small Finance Bank", "Federal Bank", "IndusInd Bank", "Bank of Baroda",
         "Punjab National Bank", "Canara Bank", "Union Bank of India", "IDBI Bank", "RBL Bank",
         "Standard Chartered", "HSBC", "American Express", "OneCard", "SBI Card", "Indian Bank",
         "Bank of India", "Central Bank of India", "South Indian Bank", "Karnataka Bank", "DBS Bank"]
CHANNELS = ["SMS (short, abbreviated, under 160 characters)", "SMS", "email body (a few sentences)"]
OUT = Path(os.environ.get("TEACH_OUT", Path.home() / "clutch-bench" / "train.jsonl"))
SCHEMA = {"type": "object", "properties": {"messages": {"type": "array", "items": {
    "type": "object", "properties": {"text": {"type": "string"}, "amount": {"type": "string"}},
    "required": ["text", "amount"]}}}, "required": ["messages"]}


def ollama(body: dict) -> dict:
    if url := os.environ.get("OLLAMA_URL"):  # e.g. on a Kaggle GPU
        req = urllib.request.Request(url + "/api/chat", json.dumps(body).encode(), {"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=900) as r:
            return json.loads(r.read())
    # On this laptop Ollama listens on Windows' localhost; reach it through curl.exe.
    r = subprocess.run(["curl.exe", "-s", "http://127.0.0.1:11434/api/chat", "-d", "@-"],
                       input=json.dumps(body), capture_output=True, text=True, timeout=900)
    return json.loads(r.stdout)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="qwen3:8b")
    ap.add_argument("--rounds", type=int, default=20, help="rounds over all types")
    ap.add_argument("--per-call", type=int, default=6)
    ap.add_argument("--workers", type=int, default=1)
    a = ap.parse_args()
    OUT.parent.mkdir(exist_ok=True)
    jobs = [(r, t, desc) for r in range(a.rounds) for t, desc in TYPES.items()]

    def one(job):
        r, t, desc = job
        bank, ch = random.choice(BANKS), random.choice(CHANNELS)
        prompt = (
            f"Write {a.per_call} different realistic {ch} messages that {bank} in India could send "
            f"to its customer for this situation: {desc}\n"
            "Make them varied: different wording and sentence order, merchants, people, amounts "
            "(₹1 to ₹2,00,000, written like Rs.1,250.00 / INR 499 / Rs 75), dates and reference "
            "numbers. Mask account and card numbers like XX1234. Use only made-up names.\n"
            "Write like real Indian bank alerts: terse and formulaic, usually 'Dear Customer' or no "
            "greeting, abbreviations like A/c, Avl Bal, Ref No, Txn, VPA, Info:, often ending with the "
            "bank's name or a 'Not you? call/SMS' line. No friendly chat.\n"
            "\"amount\" = the money amount of this event exactly as written in the text "
            "(not a balance or limit), or \"\" if no money moved.")
        t0 = time.time()
        try:
            res = ollama({"model": a.model, "stream": False, "think": False, "format": SCHEMA,
                          "options": {"temperature": 1.0},
                          "messages": [{"role": "user", "content": prompt}]})
            msgs = json.loads(res["message"]["content"])["messages"]
        except Exception as e:  # one bad answer shouldn't stop the run
            print(f"  {t}: skipped ({type(e).__name__})", file=sys.stderr, flush=True)
            return
        with OUT.open("a") as f:
            for m in msgs:
                if m.get("text"):
                    f.write(json.dumps({"type": t, "amount": m.get("amount", ""), "text": m["text"],
                                        "bank": bank}) + "\n")
        print(f"round {r + 1} {t}: {len(msgs)} in {time.time() - t0:.0f}s", file=sys.stderr, flush=True)

    with ThreadPoolExecutor(a.workers) as pool:
        list(pool.map(one, jobs))

if __name__ == "__main__":
    main()
