# Gaps: icici-amazonpay (Amazon Pay ICICI Bank Credit Card), verified 2026-11-30

Sources used (all ICICI official; icicibank.com now 301-redirects to icici.bank.in):
- Product page: https://www.icici.bank.in/personal-banking/cards/credit-card/amazon-pay-credit-card
- Card T&C PDF (section XXIV, rewards): https://www.icici.bank.in/content/dam/icicibank/india/managed-assets/revamp-page-images/docs/pdf/tc-for-amazon-pay-credit-card.pdf
- MITC PDF (fees, surcharges, MCC table; "last updated July 10, 2026"): https://www.icici.bank.in/content/dam/icicibank/india/managed-assets/revamp-page-images/docs/pdf/mitc-cc-gk-t.pdf

## Not modelled / unverified
1. **Non-Prime earn rate**: T&C XXIV.8 says 3% on amazon.in for cardholders without Amazon Prime.
   The record uses the Prime rate (5%, XXIV.7) because the app has no Prime flag yet.
   Non-Prime users will see 2 points too high on Amazon until that flag exists.
2. **Gold coins on Amazon** are excluded from the 5%/3% rate (XXIV.7/8). We can't express that per product.
3. **International transactions earn no rewards** (w.e.f. Oct 11, 2025, XXIV.11). The card record has no
   "international" exclusion field. The engine should zero rewards when `isInternational` is true; not enforced by data.
4. **EMI transactions** (including EMI on call) earn no rewards (XXIV.17). Covered only via cash MCCs; EMI has no MCC.
5. **Utility exclusion only applies outside Amazon** (XXIV.12). Utility MCCs are in `reward_excluded_mcc`
   globally, so a bill paid via Amazon Pay may be wrongly shown as 0% instead of 2%.
6. **2% rule**: the T&C says "digitally fulfilled categories (e.g. mobile recharges, bill payments) via Login and
   Pay with Amazon Pay and physical gift cards". The product page says "2% on 100+ partner merchants" but its
   FAQ says 1% at partner merchants, so the page contradicts itself. The record follows the T&C (2%) and maps it to the merchant id
   `amazon-pay`, which the resolver must assign when the payment goes through Amazon Pay checkout. Recharges and bills on
   amazon.in itself are probably 2% rather than 5%, but the T&C wording doesn't make this clear.
7. **Point value**: the T&C calls them "Reward Points" but states the earn rate as a % of the transaction amount,
   credited as Amazon Pay balance. So it's modelled as `rate_pct` (cashback-equivalent). No explicit "1 point = ₹1"
   statement was found.
8. **Caps**: none stated on any official page, so none are modelled.
9. **min_txn_inr**: not stated.
10. **Fuel waiver limits** (min/max txn, per-cycle cap): the MITC says only "Surcharge waiver of 1% of transaction value on
    all petrol pumps". No limits are stated, so they're left out.
11. **Education fee** (1%, w.e.f. Nov 15, 2024) applies only to payments "made through third-party apps". The schema
    can't express a channel condition, so it's left out of `surcharges`.
12. **Fee waiver spend**: not applicable (no joining or annual fee).

## Interpretations
- Reward-excluded MCCs come from the MITC "Transaction categories" table for the categories the T&C excludes: fuel, rent,
  education, utility, tax (9311, 9313) and cash. Gold/silver/precious metals (XXIV.13) have no MCC in the MITC, so they're
  mapped to 5944 using the standard jewellery mapping.
- Government MCCs are not excluded; the T&C excludes only "tax-related payments".
- Surcharge thresholds: the MITC says "exceeding ₹50,000" / "exceeding ₹10,000". These are stored as `min_txn_inr` 50000 / 10000,
  so exactly ₹50,000 / ₹10,000 is off by one rupee. Wallet load is "₹5,000 or more", stored as 5000.
- Forex: the MITC shows a 1.99% mark-up as the current charge (w.e.f. Oct 1, 2025; earlier 3.5%). The product page also says 1.99%.
- Network: Visa, from the MITC ("rates provided by VISA") and the product-page card image.
- Merchant category labels (amazon → electronics, amazon-pay → other) are our labels, not bank facts.
