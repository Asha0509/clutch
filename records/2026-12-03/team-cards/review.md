# Review: team-cards
Date: 2026-12-03

## What
- The team's credit cards are now in clutch-data (67e7a06, catalogue 2026.12.03-3, 34 cards):
  - new: HSBC Visa Platinum, IDBI Winnings RuPay Select, IndusInd Legend, Standard Chartered Rewards;
  - existing ones re-checked: Amazon Pay ICICI, and Kotak League Platinum, whose network is now set to RuPay.
- The catalogue schema and model have a `benefits[]` field. Card detail shows benefits with what's left this period, "claim soon" and "use most". Check-ins are stored in the `benefit_uses` table (db v4), in commit a192b55.

## How
- One entry agent per card, using brief 3: the bank's own sources only, benefits included.
- A crawl of each host, one at a time, then `validate_numbers` (all OK) and `make check` (green).

## Open
- Federal Bank (Visa Signature, probably Signet) is blocked: federal.bank.in serves a bot-check page. The user needs to save the pages.
- No points value yet for HSBC (shown only in the app) or IDBI (the FAQ says "0.25 paisa", a likely typo).
- SC Rewards' bonus above ₹20k a cycle is modelled as a milestone, so rewards above that are under-counted.
- Debit cards (HSBC, IndusInd Platinum, ICICI Platinum) aren't modelled yet: bank debit offers already work through `instrument: debit`.

## Code Quality Check
- Redundant files: none
- Security: no secrets, and no user card details. The card list is product names only.
