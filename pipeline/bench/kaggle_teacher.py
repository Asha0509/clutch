"""Builds and pushes the teacher as a private Kaggle GPU notebook (only synthetic prompts go there).

    ~/clutch-bench/.venv/bin/python pipeline/bench/kaggle_teacher.py [--rounds 30]
Then:  kaggle kernels status <user>/clutch-teacher ; kaggle kernels output <user>/clutch-teacher -p <dir>
"""

import argparse
import json
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = Path.home() / "clutch-bench" / "kaggle-teacher"
KAGGLE = str(Path.home() / "clutch-bench/.venv/bin/kaggle")

BOOT = '''
import os, subprocess, time, sys, urllib.request
subprocess.run("curl -fsSL https://ollama.com/install.sh | sh", shell=True, check=True)
os.environ["OLLAMA_NUM_PARALLEL"] = "4"
subprocess.Popen(["ollama", "serve"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
for _ in range(60):
    try:
        urllib.request.urlopen("http://127.0.0.1:11434/api/version"); break
    except Exception:
        time.sleep(2)
subprocess.run(["ollama", "pull", "qwen3:8b"], check=True)
os.environ["OLLAMA_URL"] = "http://127.0.0.1:11434"
os.environ["TEACH_OUT"] = "/kaggle/working/train.jsonl"
sys.argv = ["teach", "--rounds", "{rounds}", "--workers", "4"]
'''


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rounds", type=int, default=30)
    a = ap.parse_args()
    user = subprocess.run([KAGGLE, "config", "view"], capture_output=True, text=True).stdout
    user = next((l.split(":", 1)[1].strip() for l in user.splitlines() if "username" in l), None)
    if not user or user == "None":
        user = subprocess.run([KAGGLE, "kernels", "list", "--mine", "--csv"], capture_output=True,
                              text=True).stdout.splitlines()[1].split("/")[0]
    OUT.mkdir(parents=True, exist_ok=True)
    teach = (HERE / "teach.py").read_text().replace("from types_ import TYPES\n", "")
    code = (HERE / "types_.py").read_text() + BOOT.format(rounds=a.rounds) + teach
    (OUT / "teacher.py").write_text(code)
    (OUT / "kernel-metadata.json").write_text(json.dumps({
        "id": f"{user}/clutch-teacher", "title": "clutch-teacher", "code_file": "teacher.py",
        "language": "python", "kernel_type": "script", "is_private": True, "enable_gpu": True,
        "enable_internet": True, "dataset_sources": [],
        "competition_sources": [], "kernel_sources": []}, indent=1))
    subprocess.run([KAGGLE, "kernels", "push", "-p", str(OUT)], check=True)
    print(f"Pushed {user}/clutch-teacher")


if __name__ == "__main__":
    main()
