# Review: Phase 5 (categoriser)
Date: 2026-11-30 · Commits: c9d58a2, eb09d03

## What
- `categoriser/extract_osm.py`: about 99k labelled names from the Geofabrik western and northern
  India zones, mapped from shop/amenity tags (ODbL attribution kept in the weights).
- `categoriser/data/brands.csv`: 497 hand-labelled Indian brands (Clutch's own labels).
- `categoriser/train.py`: TF-IDF char_wb 2–4 → LogisticRegression, capped at 6,000 per class, brands
  weighted ×5. Exports `packages/clutch_engine/assets/categoriser.json` (2.7 MB, 4 dp) and a
  50-name parity fixture.
- `packages/clutch_engine/lib/src/categoriser.dart`: the same maths in pure Dart. Wired into
  `resolveScan` (loaded once on the first scan, and in the background isolate).

## Results (report.md)
| Held-out | Accuracy | Answers at ≥0.7 | Accuracy there |
|---|---|---|---|
| OSM names | 80.6% | 69.4% | 94.7% |
| Brands | 60.0% | 39.0% | 84.6% |

Below the plan's 85% bar on raw accuracy. That bar is defined on 500 real UPI merchant names, which
only exist after the pilot. The 0.7 gate means a wrong guess is rare: otherwise the user is asked
once and the answer is remembered for that payee.

## Next
Retrain on pilot names (with consent), add the southern zone, and try word n-grams alongside
character n-grams.
