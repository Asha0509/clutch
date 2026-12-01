# Review: 2026-12-01 (integration, catalogue to 25+, offers, privacy, engine rules)

## What
- **Sync and wiring:** six `make sync-ui` merges, the golden tests tagged so `make check` skips them on
  Linux (#4), every screen routed to real data, onboarding on first launch, and widget providers
  (Kotlin) with tap routing.
- **Contract (additive):** `openPayApp`, `dismissAlert`, `pilotStats`, `deleteAllData`,
  `appLockEnabled`/`setAppLock`/`unlock`, `exportBackup`/`importBackup`.
- **Catalogue:**
  - 20 cards now, with batch 3 in progress;
  - 22 offers (ICICI, Axis, SBI);
  - the IDFC network confirmed as Visa by the founder;
  - SBI crawled locally, because SBI blocks GitHub's foreign IP addresses.
- **Schema and engine:**
  - rules: international match, per-rule min/max amount, `ignores_exclusions`, `days_of_week`, `require_all`;
  - fees: flat, capped, and charged on cycle or monthly totals;
  - caps on spend, `over_cap: none`, fractional points, `fuel_waiver.merchants`;
  - offers: `excluded_card_ids`;
  - bank names normalised for matching;
  - cashback rounded down to the rupee where the bank says so.
- **Pipeline:**
  - the public `clutch-data` repo publishes the catalogue, which the app fetches with a conditional
    GET (200, then 304);
  - validator bugs fixed ("Rs.1,50,000"; card-level `sources[]` was ignored);
  - crawler: PDF pages closed after reading (memory), and a guard against pages whose text suddenly
    shrinks (bot walls).
- **Data:** an end-to-end bank-change test, a weekly quick-add reminder, app lock and an encrypted backup.
- **Cleanup:** a ponytail audit removed 164 net lines.

## Key decisions
- Numbers that come from a bank's stated rule rather than its literal text go in
  `reviewed_numbers.json`, with the reason in the gaps file (the Amex point value, the ICICI Coral
  milestone ladder).
- A points card with no ₹ value per point is valued at ₹0, not guessed (ICICI Coral).
- Backups are plain text you copy and paste (the UI has no file plugin), using PBKDF2 then AES-GCM.
  Adds one dependency: `cryptography`.
- Periods whose start can't be known for a given user (statement quarters, half years) are not
  modelled.

## Errors found by tests
- QR parsing: a bad `%` escape threw ArgumentError (Phase 1, fixed).
- Duplicate payment ids when two payments are confirmed in the same instant (found by the change-flow test, fixed).
- A Kotak cap was derived rather than stated (933 should have been 932): replaced with a spend cap.
- IndusInd's 0.7 points per ₹100 would have parsed as 0: fractional points added.
- SBI Yatra: a bot-wall response got cached, then kept by a 304 reply. The shrink guard now catches this.

## Tests
- Engine: 102 golden tests. App: 48 tests, plus the goldens, which are skipped on Linux.
- Pipeline: 13 tests in clutch-data and 2 in this repo.

## Code quality
- Ponytail audit cuts applied.
- No secrets in either repo.
- The public repo was scanned for personal data before it was created.
