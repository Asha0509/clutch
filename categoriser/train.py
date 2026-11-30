"""Merchant name → spend category. Logistic regression on character n-grams.

    uv run --with scikit-learn --with numpy python train.py <osm_names.csv>

Writes:
  ../packages/clutch_engine/assets/categoriser.json   weights for the Dart engine
  ../packages/clutch_engine/test/fixtures/categoriser_parity.json  50 names + expected output
  report.md                                            held-out accuracy

The phone runs this as a plain dot product in Dart (no ML runtime). Below 0.7
confidence the app asks the user instead of guessing.

Training data: OpenStreetMap India names (© OpenStreetMap contributors, ODbL)
labelled from shop/amenity tags, plus ~500 hand-labelled Indian brands
(data/brands.csv).
"""

import csv
import json
import pathlib
import random
import sys

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import train_test_split

HERE = pathlib.Path(__file__).resolve().parent
ENGINE = HERE.parent / "packages/clutch_engine"
CAP_PER_CLASS = 6000
BRAND_WEIGHT = 5
SEED = 7
DECIMALS = 4


def load(path):
    with open(path, newline="", encoding="utf-8") as f:
        return [(r["name"].strip(), r["category"]) for r in csv.DictReader(f) if r["name"].strip()]


def dedupe_and_cap(rows, rng):
    seen, by_cat = set(), {}
    for name, cat in rows:
        key = name.lower()
        if key in seen:
            continue
        seen.add(key)
        by_cat.setdefault(cat, []).append((name, cat))
    out = []
    for items in by_cat.values():
        rng.shuffle(items)
        out += items[:CAP_PER_CLASS]
    return out


def softmax(z):
    z = z - z.max(axis=1, keepdims=True)
    e = np.exp(z)
    return e / e.sum(axis=1, keepdims=True)


def predict_exported(model, names):
    """What the Dart port must compute, from the exported (rounded) weights."""
    vec = TfidfVectorizer(analyzer="char_wb", ngram_range=tuple(model["ngram_range"]),
                          vocabulary=model["vocabulary"], lowercase=True)
    vec.idf_ = np.array(model["idf"])
    x = vec.transform(names)
    z = x @ np.array(model["coef"]).T + np.array(model["intercept"])
    return softmax(np.asarray(z))


def main(osm_path):
    rng = random.Random(SEED)
    osm = dedupe_and_cap(load(osm_path), rng)
    brands = load(HERE / "data/brands.csv")

    osm_train, osm_test = train_test_split(
        osm, test_size=0.15, random_state=SEED, stratify=[c for _, c in osm])
    brand_train, brand_test = train_test_split(
        brands, test_size=0.2, random_state=SEED, stratify=[c for _, c in brands])
    train = osm_train + brand_train * BRAND_WEIGHT

    vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 4), max_features=20000,
                          lowercase=True, dtype=np.float64)
    x = vec.fit_transform([n for n, _ in train])
    clf = LogisticRegression(max_iter=3000, C=4.0)
    clf.fit(x, [c for _, c in train])

    model = {
        "version": 1,
        "classes": list(clf.classes_),
        "ngram_range": [2, 4],
        "vocabulary": {k: int(v) for k, v in vec.vocabulary_.items()},
        "idf": [round(float(v), DECIMALS) for v in vec.idf_],
        "coef": [[round(float(v), DECIMALS) for v in row] for row in clf.coef_],
        "intercept": [round(float(v), DECIMALS) for v in clf.intercept_],
        "attribution": "Trained on OpenStreetMap data (c) OpenStreetMap contributors, ODbL 1.0",
    }

    def report(rows, label):
        names = [n for n, _ in rows]
        p = predict_exported(model, names)
        pred = [model["classes"][i] for i in p.argmax(1)]
        conf = p.max(1)
        truth = [c for _, c in rows]
        acc = np.mean([a == b for a, b in zip(pred, truth)])
        sure = conf >= 0.7
        acc_sure = np.mean([a == b for a, b, s in zip(pred, truth, sure) if s]) if sure.any() else 0
        return (f"| {label} | {len(rows)} | {acc:.1%} | {sure.mean():.1%} | {acc_sure:.1%} |")

    lines = [
        "# Categoriser report",
        "",
        "| Held-out set | n | Accuracy | Share at ≥0.7 confidence | Accuracy at ≥0.7 |",
        "|---|---|---|---|---|",
        report(osm_test, "OSM names (15%)"),
        report(brand_test, "Hand-labelled brands (20%)"),
        "",
        "Bar to ship (plan): ≥85% on 500 **real UPI merchant names**. That set doesn't exist until",
        "pilot users share data, so these numbers are a proxy, not the bar.",
        "",
        f"Training: {len(osm_train)} OSM names + {len(brand_train)} brands ×{BRAND_WEIGHT}. "
        f"Features: {len(model['vocabulary'])} char n-grams (2–4, char_wb). Classes: {len(model['classes'])}.",
    ]
    (HERE / "report.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))

    out = ENGINE / "assets/categoriser.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps(model, separators=(",", ":")))
    sample = [n for n, _ in rng.sample(osm_test, 40)] + [n for n, _ in brand_test[:10]]
    probs = predict_exported(model, sample)
    (ENGINE / "test/fixtures/categoriser_parity.json").write_text(json.dumps([
        {"name": n, "category": model["classes"][int(p.argmax())], "confidence": float(p.max())}
        for n, p in zip(sample, probs)
    ], indent=1, ensure_ascii=False))
    print(f"wrote {out} ({out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main(sys.argv[1])
