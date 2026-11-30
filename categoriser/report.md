# Categoriser report

| Held-out set | n | Accuracy | Share at ≥0.7 confidence | Accuracy at ≥0.7 |
|---|---|---|---|---|
| OSM names (15%) | 6726 | 80.6% | 69.4% | 94.7% |
| Hand-labelled brands (20%) | 100 | 60.0% | 39.0% | 84.6% |

Bar to ship (plan): ≥85% on 500 **real UPI merchant names**. That set doesn't exist until
pilot users share data, so these numbers are a proxy, not the bar.

Training: 38112 OSM names + 397 brands ×5. Features: 20000 char n-grams (2–4, char_wb). Classes: 16.
