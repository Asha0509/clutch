"""Option C: character n-gram TF-IDF + logistic regression (the categoriser's method; pure Dart on the phone).

    ~/clutch-bench/.venv/bin/python pipeline/bench/eval_tfidf.py
"""

import json
import time

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression

from data import BENCH, SETS, focus, jsonl, train
from score import report

rows = jsonl(BENCH / "gen.jsonl") + train()
vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 5), max_features=30000, sublinear_tf=True,
                      lowercase=True)
clf = LogisticRegression(max_iter=3000, C=4.0)
clf.fit(vec.fit_transform([r["text"] for r in rows]), [r["type"] for r in rows])

results, n, t0 = {}, 0, time.time()
for name, load in SETS.items():
    test = load()
    pred = clf.predict(vec.transform([focus(r["text"]) for r in test]))
    results[name] = [(r, p, "") for r, p in zip(test, pred)]
    n += len(test)
print(report("C tfidf-logreg + focus", results, (time.time() - t0) / n))
size = len(json.dumps({"v": vec.vocabulary_, "c": clf.coef_.round(4).tolist()}, default=int))
print(f"Model size as JSON: {size / 1e6:.1f} MB")
