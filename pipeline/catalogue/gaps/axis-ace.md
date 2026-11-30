# Gaps: axis-ace (Axis Bank ACE Credit Card)

Verified 2026-11-30. Sources used:
- Product page (fees, fuel waiver, surcharges, forex): https://www.axis.bank.in/cards/credit-card/axis-bank-ace-credit-card
  (www.axisbank.com/retail/cards/credit-card/axis-bank-ace-credit-card 301-redirects here)
- Cashback T&C PDF (rates, cap, exclusions): https://www.axis.bank.in/docs/default-source/default-document-library/axis-bank-ace-credit-card-tncs.pdf
- Revision notice eff. 20 Jun 2025 (exclusions by spend category, fee-waiver exclusions): https://www.axis.bank.in/docs/default-source/default-document-library/credit-cards/terms-and-conditions-axis-bank-ace-credit-card.pdf
- Revision notice eff. 28 Aug 2026 (DCC 3.5%, gift cards and tolls earn nothing): https://campaign.axis.bank.in/generic/terms-and-conditions-generic-all.pdf
- Network: press release title "Axis Bank launches ACE Credit Card in collaboration with Google Pay and Visa":
  https://www.axis.bank.in/about-us/press-releases/axis-bank-launches-ace-credit-card-in-collaboration-with-google-pay-visa

## Not verified / not modelled
1. **Network**: no network is stated on the product page or T&C; `visa` comes only from the launch press-release title (official domain). Confirm from MITC or card art if possible.
2. **5% rule is Google Pay-only (Android) and limited to bill pay / recharges** (postpaid, prepaid, DTH, electricity, water, gas, LPG, broadband). The schema can't say "utility MCC AND paid via Google Pay", so the rule matches merchant `google-pay`. Utility (4900) and telecom (4814) are in `reward_excluded_mcc` because the bank excludes them on every other platform. Exclusion is checked before matching, so a Google Pay bill payment that resolves to the biller's MCC 4900/4814 will show ₹0. That is an understatement, which is the safer error. Needs a schema change ("platform" condition) to model correctly.
3. **Gift cards** and **bridge/road fees & tolls** are excluded from cashback, but there is no MCC for them in the standard table, so they are not in `reward_excluded_mcc`.
4. **EMI transactions, card fees, payment of outstanding** earn no cashback. These are not MCC-based and are not modelled.
5. **Cumulative surcharges are not modelled** (the schema's `min_txn_inr` is per transaction, not per cycle): 1% on utilities once cycle spend reaches ₹25,000; 1% on wallet loads at ₹10,000+; 1% on fuel at ₹50,000+; 1% on online skill-based gaming at ₹10,000+ (all per statement cycle, from 20 Dec 2024).
6. **Education surcharge applies only to payments via third-party apps**. It is modelled on the education MCCs, so a direct payment to a school will show a 1% fee it would not actually pay (overstates the fee).
7. **Fee waiver**: the bank says spends "greater than ₹2,00,000". Stored as 200000.
8. **Joining fee waiver** (₹10,000 spend within 45 days of card set-up) has no schema field, so it is not modelled.
9. **Rounding**: cashback is rounded to the nearest rupee per transaction. Not modelled.
10. **No milestones**: none are stated by the bank. Lounge visits (4 per calendar year) are not part of the schema.
11. **Dining "up to 15% off"** appears on the product page's value chart; it is an offer (Dining Delights), so it is left out.
12. The product page says the T&C "will be updated w.e.f 28th August'26"; the linked PDF only covers DCC, late fees, gift cards and tolls. No change to the cashback rates was found.

## Interpretation / MCC mapping (bank lists words, mapped with the standard table)
- Utility spends (non-Google Pay) → 4900; Telecom → 4814
- Fuel → 5541, 5542, 5983
- "Clock, Jewelry, Watch & Silverware Stores" → 5944
- Insurance Services → 6300, 5960
- Financial Institutions / Cash Withdrawal → 6010, 6011, 6012, 6051
- Rental payments → 6513; Wallet load → 6540
- Educational Services → 8211, 8220, 8241, 8244, 8249, 8299
- Government Services → 9211, 9222, 9311, 9399, 9402
- Fee waiver excludes Rent (MCC 6513) and wallet load (MCC 6540). The bank gives these codes itself, and they are stored as `milestone_excluded_mcc`.
- "Bills on Google Pay" → merchant `google-pay` (category label `utilities`). Ola → `travel`. Swiggy and Zomato → `dining`.
