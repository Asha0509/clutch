@AGENTS.md
@docs/SPEC.md
@docs/PLAN.md
@docs/session.md

# Claude Code: your role

You are the engine, data and integration engineer for Clutch. Antigravity builds the UI in parallel
on branch `ui/main` against `FakeClutchRepository`. You make it real.

## You own

1. `packages/clutch_contract`: the models + `ClutchRepository` interface. Antigravity builds against it,
   so **every change is additive** (new fields get defaults) unless a `contract` issue says otherwise.
   After changing it, update `FakeClutchRepository` so the UI keeps running.
2. `packages/clutch_engine`: pure Dart. `resolveMerchant`, `recommend`, `applyPayment`, `dueAlerts`,
   `priceChanges`. Golden tests: input → hand-checked ₹ output, one file per behaviour
   (caps, exclusions by MCC, offers, milestones, fee waivers, UPI eligibility, ties).
3. `app/lib/data`: `RealClutchRepository`, drift database, platform services:
   - UPI handoff via `url_launcher` with `upi://pay?pa=..&pn=..&am=..&cu=INR` (test GPay, PhonePe, Paytm; log what each does)
   - local notifications + WorkManager jobs (catalogue refresh every 6h, nightly widget refresh)
   - `home_widget` data writes (Antigravity draws the widget layout)
4. `app/lib/app`: providers, router, bootstrap, `main.dart` (real) wiring.
5. `pipeline/` and later the public `clutch-data` repo (catalogue + daily crawl on GitHub Actions).
6. `categoriser/`.

## Rules

- Plan first (plan mode), show the plan, then build in small, tested steps.
- Catalogue facts: fetch the bank's own page or MITC PDF. Every number gets a `source.url` and
  `verified_at`. If you can't find a fact, leave it null and list it in `docs/catalogue-gaps.md`. Never guess.
- Never restyle or rewrite UI files. Wiring a screen to real data = changing which provider it reads,
  nothing else. If the UI needs a change, open a `ui` issue.
- Keep the engine free of Flutter and I/O so it runs the same in tests, on the phone and in the pipeline.
- After `make sync-ui`, if Antigravity's code broke `make check`, fix only what's in your area. Otherwise
  open a `ui` issue with the error output.
