# Review: Phase 2 (first 10 cards)
Date: 2026-11-30

## What
Ten cards entered from the banks' own pages and PDFs into `pipeline/catalogue/cards/`:
hdfc-millennia, hdfc-swiggy, hdfc-tata-neu-infinity, sbi-simplyclick, sbi-cashback,
icici-amazonpay, axis-ace, axis-flipkart, idfc-first-millennia, amex-mrcc. Also:
- the NPCI credit-on-UPI blocked MCCs (UPI Consolidated Circular, 18 Sep 2026, Annexure F);
- Clutch's MCC → category table;
- a merged merchant table (36 brands);
- `pipeline/build_catalogue.py` (schema, sanity bounds and the build);
- `docs/catalogue-gaps.md`.

## How
- Entry: 10 agents in parallel, one per card, under a shared brief: official bank domains only,
  nothing guessed, a source on every section, and gaps logged per card.
- Verification: 10 separate agents in parallel. Each re-fetched every cited URL and classified each
  fact as matched, mismatched or not found. They only reported; I applied the fixes.

## Sub-agents used
- 10 entry agents (in parallel), then 10 verifier agents (in parallel). That is 10 of 10 at a time.
- Time saved: roughly 10× compared with entering and checking one card at a time.

## Results
- **0 mismatches** across 10 cards. Confirmed facts per card:
  millennia 28, swiggy 27, tata neu 56, simplyclick 34, ace 35, flipkart 31, idfc 24,
  icici 23, amex 14, sbi-cashback (see logs).
- Fixes from verification:
  - Dropped MCC 6012 from every "cash" mapping. It is a general financial-institutions code, and it
    came from my own brief's mapping table.
  - hdfc-millennia: networks set to unknown. The only source was a stale, uncited page.
  - axis-ace: added tolls (MCC 4784).
  - Cited the right documents for forex and fees, using the new card-level `sources[]` (additive
    schema field) for amex, simplyclick, icici, millennia and tata neu.
  - hdfc-swiggy: the fee is now cited to the product page.

## Key decisions
- An unknown network is `networks: []` (schema relaxed) rather than a guess. The user picks the
  network when adding the card.
- Forex markups read from merged MITC table cells (Millennia 3.5%, Tata Neu 2%) are kept, cited and
  flagged. Both readers agreed on the reading.
- Rules the schema can't express are listed in `docs/catalogue-gaps.md` with their effect, instead
  of being approximated.

## Code quality check
- Redundant files: none.
- Security: no secrets. Agents used only official domains, and downloads went to scratch dirs.
- Checklist: n/a.
