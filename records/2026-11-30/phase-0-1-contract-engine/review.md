# Review: Phases 0–1 (contract + engine)
Date: 2026-11-30 · Commits: 2854d66, 692bea7, 870f998, 66ea071

## What
- Contract (additive): `BankAccount` and the account methods on the repository; `UserCard.upiLinked`,
  `Purchase.isInternational`, `Recommendation.note`, `Merchant.qrAmountPaise`; catalogue models
  (`catalogue.dart`) with hand-written `fromJson`.
- `packages/clutch_engine/schema/catalogue.schema.json`, plus a fictional fixture catalogue.
- Engine: `resolveMerchant`/`parseUpi`, `recommend`, `applyPayment`, `capStatuses`,
  `milestoneStatuses`, `dueAlerts`, `priceChanges`.

## Why
The UI builds against the contract, so it had to settle first. The engine is the product: every rupee
on screen comes from it.

## Key decisions
- The catalogue JSON keeps the bank's own units (rupees, %, points per ₹X), so the pipeline's
  "numbers must appear in source" check is a plain text search. The Dart side converts to int paise
  and basis points.
- Tracker state is the payment log. Caps, milestones and offer use are recomputed from it
  (marked with a `ponytail:` comment: add snapshots if it gets slow).
- Milestone chance: 1 if on pace; 0 if the spend needed is over 3× the current daily pace × days left;
  0.5 otherwise; 0.5 with no history. The 3× figure is a heuristic to tune on pilot data.
- Payees with no merchant code that aren't in the merchant table count as people. For P2PM this
  gives the right card answer, because NPCI blocks credit-on-UPI for P2PM too.
- Credit and debit card offers never apply on a UPI QR.
- `applyPayment` takes a `Wallet` (an extra argument beyond the plan doc's signature), because a
  method id has to be mapped to its catalogue card.

## Test tags
`test/golden/*_test.dart`: caps, mcc_exclusions, offers, milestones, fee_waiver, upi_eligibility,
ties, fees (surcharge/fuel/forex), resolve_merchant, tracker, due_alerts, price_changes,
recommend. Every rupee figure has its hand calculation in a comment.

## Sub-agents used
None. The work was sequential and every piece depended on the one before.

## Code quality check
- Redundant files: the stub `engine_test.dart` was removed.
- Security: no I/O, no secrets. QR parsing tolerates malformed input (see logs).
- Checklist: none in the repo root.
