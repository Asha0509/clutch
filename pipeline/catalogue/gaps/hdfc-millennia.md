# Gaps: hdfc-millennia (HDFC Bank Millennia Credit Card)

Verified 2026-11-30. HDFC now serves its site from `hdfc.bank.in` (the RBI-mandated `.bank.in` domain);
`hdfcbank.com/personal/pay/cards/millennia-cards/millennia-cc-new` 301-redirects there.

## Sources used
- Product page: https://www.hdfc.bank.in/credit-cards/millennia-credit-card
- T&C (published 20 Jul 2026, pages 2-6 dated 25 Apr 2025): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/millennia-credit-card/pdf/millennia-tnc-20th-jul26.pdf
- FAQ (06 Feb 2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/millennia-credit-card/pdf/faq-millennia.pdf
- Milestone FAQ: https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/millennia-credit-card/pdf/quarterly-spends-milestone-program.pdf
- MITC (v4.20, updated 26 Nov 2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/personal-mitc/mitc-in-english.pdf
- Old official AMP features page (networks only): https://v.hdfc.bank.in/htdocs/amp/credit_card/millenia_features.html

## Not verified / not modelled
1. **Networks (stale source).** The current product page, T&C, FAQ and MITC don't name a network. The only official
   statement is the old AMP features page ("Millennia Credit Card - MasterCard/Diners Club/Visa Credit Card Lounge
   program"), which still describes lounge access that ended 1 Dec 2023. I copied visa/mastercard/diners from it.
   Re-check whether Diners Millennia is still issued.
2. **Forex markup 3.5% (interpretation).** In the MITC fee table, the "Foreign Currency Transactions" cell reading
   3.50% is a merged cell that starts at the Regalia First row on page 3 and runs, with no border, through page 4,
   where Millennia sits. No other value appears in that column before page 6, so I read Millennia as 3.5%.
3. **Uber 5% only on MCC 4121** (travel/commute). The schema can't combine a merchant with an MCC, so the 5% rule
   matches every Uber spend.
4. **10 merchants via SmartBuy/PayZapp earn 1%, not 5%** (FAQ Q15). Channel-of-aggregator isn't modelled.
5. **5% only where the merchant's TID/MID is registered**, and only on non-EMI spends. EMI isn't modelled.
6. **Education via third-party apps** (CRED, Paytm, etc.) earns no rewards and carries a 1% fee (max ₹3,000/txn).
   Direct payments to the institution earn and are free. This can't be told apart by MCC (8211,8220,8241,8244,8249,8299),
   so it's left out of both `reward_excluded_mcc` and `surcharges`.
7. **Surcharge caps.** Rent, fuel (>₹15,000) and utility (>₹50,000) fees are each capped at ₹3,000 per transaction.
   The schema has no surcharge cap field; the cap is in the label only. Insurance is explicitly not a utility.
   The rent fee wording covers "CRED, PayTM, Cheq, MobiKwik, Freecharge, and others ... for txns under MCC 6513".
   I modelled it as every 6513 transaction.
8. **Cap period conflict.** The 20 Jul 2026 T&C table header says "Maximum CashBack / CashPoints per Cycle". The
   detailed T&C, FAQ Q11 and posting rules all say **calendar month** (1,000 CashPoints each for 5% and 1%). I used
   `calendar_month`.
9. **Wallet/gift-card/voucher loads (MCC 6540), conflicting sources.** FAQ Q13 (Feb 2026) says 6540 earns 1%. The
   20 Jul 2026 T&C says "Wallet loading ... will NOT earn Reward Points. Wallet MCC: 6540", and the 1% T&C excludes
   6540. The same 20 Jul 2026 page also says gift/prepaid card loads and vouchers count as "other spends". I went with
   the newest explicit MCC statement and excluded 6540, which can under-state but never over-state.
10. **Cashback is paid as CashPoints** (1 CashPoint = ₹1 against the statement; min 500 to redeem; ₹50 redemption
    fee since 1 Aug 2024; max 3,000 per month for statement credit; 1 CP = ₹0.30 on SmartBuy flights/hotels/catalogue;
    lapse after 2 years). Modelled as `rate_pct`, with no `point_value_inr` because the schema says it's absent for
    cashback cards. The ₹50 fee isn't modelled.
11. **Milestone.** The ₹1,000 voucher (or 1 domestic lounge access, your choice) is paid on net spends of ₹1 lakh per calendar
    quarter. Fees/charges and SmartEMI/Dial-an-EMI don't count, and merchant EMI principal counts as paid. No MCC
    exclusions are stated, so `milestone_excluded_mcc` is omitted.
12. **Not included:** the opt-in Global Value Proposition (GVP) program (1% on international spends up to ₹1,000 per
    cycle, ₹2,000 travel voucher on ₹1.5 lakh international spend), the welcome 1,000 CashPoints on paying the joining
    fee, the Swiggy Dineout 10% discount and the SmartBuy/PayZapp "up to 10%" offers.

## MCC mappings (words to codes, standard table)
- "Fuel" -> 5541, 5542, 5983
- "Rent payments" -> 6513 (also stated by the bank)
- "Wallet" -> 6540 (stated by the bank)
- "Govt related txns" -> 9211, 9222, 9311, 9399, 9402
- "Cash Advances" -> 6010, 6011, 6012, 6051 (EMI/cash/quasi-cash row)
- Utility surcharge -> 4900
- "No minimum transaction value for earning" (FAQ Q8) -> `min_txn_inr: 0`
