# Review: Phase 3 (app/lib/data, app/lib/app)
Date: 2026-11-30 · Commits: 1f42d15, 39b7707, ba181bd, eb09d03

## What
- drift database: cards, accounts, payments, suggestions, merchant overrides, the catalogue cache
  (with the previous version kept for pricing changes) and seen alerts.
- `RealClutchRepository`: every contract method goes through the engine. Savings and missed savings
  are frozen at confirm time, so a catalogue update never rewrites history.
- `CatalogueStore`: seed asset → DB cache → conditional GET (`If-None-Match`), at most every 6 h,
  never throws.
- Platform:
  - UPI handoff with `%20` encoding (some apps show `+` literally), plus a fallback without the amount;
  - local notifications with deep links;
  - WorkManager jobs (6 h catalogue refresh, nightly refresh);
  - `home_widget` keys (issue #2).
- App: providers, a router covering every deep link (placeholders until the UI lands), bootstrap
  and the real `main.dart`.

## Key decisions
- The UI reads `clutchRepositoryProvider` from `ui/providers.dart` (Antigravity's, which defaults to
  the fake). `main.dart` overrides it with the real repository, so the UI needs no change. It is
  marked `TODO(sync-ui)` until that file is on main.
- Alerts are recomputed from state, not stored. `seen_alerts` stops repeat notifications and keeps
  dismissed alerts hidden.
- Bank changes are priced on demand from the current and previous catalogue, so there's no
  BankChange serialisation.

## Not done
- `make sync-ui`: `ui/main` has no commits yet.
- An APK build and the on-device UPI test: there's no Android SDK in WSL (`docs/upi-handoff.md`).
- Native widget provider classes: they wait on Antigravity's layouts.

## Tests
`app/test/real_repository_test.dart` (9 tests, in-memory drift):
- card round-trip and the single-default rule;
- recommend matches the engine golden and logs the suggestion;
- confirm moves savings, insights and offer use;
- missed savings;
- the category override is remembered;
- offers and bank-change pricing;
- notify-once;
- seed info;
- categoriser on an unknown payee.

## Code quality check
- Redundant files: none.
- Security: no card numbers stored (last 4 digits only), no secrets. The catalogue URL is public. A
  bad catalogue download is rejected by parsing before it's stored.
