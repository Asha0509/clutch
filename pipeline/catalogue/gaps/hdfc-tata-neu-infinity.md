# Gaps: hdfc-tata-neu-infinity (verified 2026-11-30)

Sources used:
- Product page: https://www.hdfc.bank.in/credit-cards/tata-neu-infinity-hdfc-bank-credit-card
  (hdfcbank.com product URL 301-redirects here; hdfc.bank.in is HDFC's official domain)
- Card T&C (updated 24-Oct-2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/tata-neu-infinity-credit-card/pdf/tata_neu_infinity_card_tnc.pdf
- MITC (v4.20, updated 26-Nov-2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/personal-mitc/mitc-in-english.pdf
- Partner brand list (updated 14-Nov-25): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/tata-neu-plus-hdfc-bank-credit-card/pdfs/TATA_Neu_List_Brands.pdf

## Not captured
1. **Additional 5% NeuCoins on "selected categories" on the Tata Neu app/website** (product page). The
   eligible categories are not listed on any HDFC page found; only exclusions (Tata Pay, Tanishq,
   Cult.fit, Air India, Tata Play). Left out, so Tata Neu app purchases are under-estimated.
2. **Extra 1% NeuCoins via the Tata Neu UPI ID** (posted by Tata Neu, not the bank). The UPI rule uses
   the bank's 0.5% (any UPI app); label mentions the +1%. Both share the 500 NeuCoins/month cap.
3. **Annual fair-usage limits** (e.g. Croma ₹18 lakh/yr) not modelled; only the monthly ones are.
4. **Education via third-party apps (CRED, Cheq, MobiKwik…)** earns nothing and carries a 1% fee
   (max ₹4,999/txn). Not expressible by MCC (direct school payments earn and are free), so omitted.
5. **Gift card / prepaid card / voucher purchases, Smart EMI / Dial-an-EMI, card fees** earn no
   NeuCoins; no MCC in the standard table, so not in `reward_excluded_mcc`.
6. `min_txn_inr`: none stated. Welcome benefit (1,499 NeuCoins) left out (one-time).
7. Rent fee and fee caps (₹4,999/txn or /month) only appear in labels; schema has no cap field.

## Interpretations
- NeuCoins modelled as points: "X% back as NeuCoins" → X points per ₹100. Bank actually computes
  per transaction (1.5% rounded down + 3.5% rounded to nearest), so ₹100 blocks slightly under-count.
- `point_value_inr.neucoins = 1` from the product page: "1 Tata NeuCoin = ₹1 savings" (redeemable only
  on Tata Neu / Tata brands).
- Fair-usage caps (T&C Annex 1) are monthly *spend* limits for the 5% rate; converted to NeuCoin caps
  as 5% × limit: Croma ₹6L→30,000; CLiQ/Westside ₹3L→15,000; IHCL/Air India/AIX ₹8L→40,000;
  Titan/Tanishq ₹6L→30,000; 1mg/Cult/Tata Play ₹2L→10,000; Tata Pay ₹1L (w.e.f. 1-Aug-24)→5,000;
  Qmin ₹50k→2,500. Assumed each row's limit is shared by the brands in that row. Above the cap the
  engine falls back to the 1.5% default, which matches "5% = 1.5% base + 3.5% additional".
- bigbasket (fair-usage ₹1L/month) is put on the shared 2,000 NeuCoins/month grocery cap (page:
  "NeuCoins earned on Grocery transactions will be capped to 2,000 per month"), the tighter reading.
- "Telecom & Cable" → category telecom + MCC 4899.
- Reward exclusions (words → MCCs via standard table): Fuel 5541/5542/5983; Wallet 6540; Rental 6513;
  Government 9211/9222/9311/9399/9402; Cash advances 6010/6011/6012/6051; Online skill gaming 5816
  (MCC stated by bank).
- Fee-waiver spend excludes "Cash on Call, Balance Transfer, Cash Withdrawal" (MITC footnote *):
  cash withdrawal → 6010/6011 in `milestone_excluded_mcc`.
- Forex markup 2%: MITC fee table, the Foreign Currency cell is merged from Infinia down through the
  Tata Neu Infinity row (checked on the rendered page).
- Utility (₹50,000), wallet (₹10,000) and gaming (₹10,000) fee thresholds are **calendar-month totals**
  with the 1% applied to the whole month's spend; modelled as `min_txn_inr`, so the engine only
  catches single payments above the threshold.
- Lounge milestone: 2 domestic lounge vouchers per calendar quarter on ₹50,000 spend; no ₹ value
  stated, so `value_inr: null`.
- Merchant categories in the merchants file are our labels (Tata Pay → utilities, Cult → other).
