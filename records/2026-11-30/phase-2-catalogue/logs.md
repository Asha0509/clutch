# Logs: Phase 2
Date: 2026-11-30

## Runs
- Entry: 10 agents, about 8–30 min each. Every card passed `build_catalogue.py --check-card`, except
  idfc-first-millennia (network not stated), which passed once `networks: []` was allowed.
- Verification: 10 agents. Mismatches: 0. NOT FOUND: networks for 4 cards, plus forex or fee
  citations that pointed at the wrong document (fixed with `sources[]`).
- Build: `OK 2026.11.30-4: 10 cards`. Engine tests: 77/77, including 3 new rounding goldens.

## Errors
### 1. MCC 6012 over-exclusion (my brief)
Root cause: the brief's word→MCC table put 6012 under "cash". It is "financial institutions –
merchandise/services" and would zero out legitimate spends.
Fix: removed from mapped exclusions on 7 cards. Kept on sbi-cashback, where SBI lists it by code.

### 2. Engine over-predicts by up to 99 paise on rounding banks
Found by the SBI verifier (T&C 11.1(v)). Fix: `reward_rounding: rupee_down` in the schema
(additive), `CatalogueCard.roundsRewardsDownToRupee`, and `_rounded()` in score.dart. Tests in
`test/golden/rounding_test.dart`.

## Final result
All checks PASS. User opted for the light records flow (no per-task test-case prompt).
