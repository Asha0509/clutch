"""Option E: a small chat model on the phone, tried here through Ollama with forced JSON output.

    python3 pipeline/bench/eval_llm.py gemma3:270m qwen3:0.6b [qwen3:8b]
"""

import json
import sys
import time

from data import SETS
from score import report
from teach import ollama
from types_ import TYPES

SCHEMA = {"type": "object", "properties": {"type": {"type": "string", "enum": list(TYPES)},
                                           "amount": {"type": "string"}}, "required": ["type", "amount"]}
GUIDE = "\n".join(f"- {k}: {v}" for k, v in TYPES.items())


def ask(model: str, text: str) -> tuple[str, str]:
    prompt = ("Classify this Indian bank message. Types:\n" + GUIDE +
              "\n\nAnswer with the type, and the money amount of the event exactly as written "
              "(not a balance or limit), or \"\" if no money moved.\n\nMessage:\n" + text)
    res = ollama({"model": model, "stream": False, "think": False, "format": SCHEMA,
                  "options": {"temperature": 0},
                  "messages": [{"role": "user", "content": prompt}]})
    try:
        j = json.loads(res["message"]["content"])
        return j.get("type", "?"), j.get("amount", "")
    except (KeyError, json.JSONDecodeError):
        return "?", ""


def main() -> None:
    for model in sys.argv[1:]:
        results, n, t0 = {}, 0, time.time()
        for name, load in SETS.items():
            results[name] = []
            for row in load():
                results[name].append((row, *ask(model, row["text"])))
                n += 1
        print(report(model, results, (time.time() - t0) / n), flush=True)


if __name__ == "__main__":
    main()
