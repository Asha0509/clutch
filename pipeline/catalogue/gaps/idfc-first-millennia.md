# Gaps: IDFC FIRST Millennia (`idfc-first-millennia`)

Verified 2026-11-30. idfcfirstbank.com now 301-redirects to **idfcfirst.bank.in** (the RBI `.bank.in` domain), so all sources are on that domain.

Sources used:
- Product page: https://www.idfcfirst.bank.in/credit-card/millennia
- MITC + Schedule of Charges (all IDFC cards): https://www.idfcfirst.bank.in/content/dam/idfcfirstbank/pdf/credit-card/MITC-Document-Customer.pdf
- Rewards update effective 18 Jun 2026 (dining/travel MCC lists): https://www.idfcfirst.bank.in/content/dam/idfcfirstbank/pdf/credit-card/FIRST-Millennia-Credit-Card-Communication-May-26.pdf
- Rewards update effective 18 Jan 2026 (₹200 base, FASTag MCC 4784, railway MCC 4111/4112): https://www.idfcfirst.bank.in/content/dam/idfcfirstbank/pdf/credit-card/FIRST-Millennia-Credit-Card.pdf

## Missing facts (blocks the build)
1. **Card network.** `networks` is left `[]`, so `--check-card` fails on `networks` (minItems 1). The product page, MITC, the two cardholder letters, the product guide (https://www.idfcfirst.bank.in/content/dam/IDFCFirstBank/CreditCards/FIRST-Millennia-Product-Guide.pdf) and the card artwork on the product page don't name Visa or Mastercard. UPI runs on a separate "FIRST Digital RuPay" add-on card, so `rupay` is not the network of this card either. A person needs to confirm the network (from a physical card, or by calling 1800 10 888).

## Rules the schema can't express (left out, not approximated)
2. **10X on international purchases.** The bank says "transactions made at international merchants". No match key exists for international spends, so these get the 3X default.
3. **10X on your birthday.** This depends on the date, so it isn't modelled.
4. **UPI (via the FIRST Digital RuPay add-on, ₹199 + GST joining and annual fee):** 1X per transaction up to ₹2,000, 3X above ₹2,000. The schema has no transaction-size tier. No `upi` rule was added because the card doesn't list `rupay`. Model it once the add-on is a separate payment method.
5. **Bonus on travel booked in the app's "FIRST Rewards Gallery":** +20% points on hotels, +10% on flights. The schema has no app-channel match.
6. **Reward cap:** points accrue "only on spends up to your credit limit per billing cycle". This depends on the user's credit limit, so there's no fixed cap.
7. **Fees that depend on the cycle total:** each is 1% of the whole category when that category's total in one statement cycle exceeds a threshold. Utilities (MCC 4814/4816/4899/4900) over ₹20,000, fuel over ₹30,000, railways (4111/4112) over ₹25,000, tolls/FASTag (4784) over ₹10,000. `surcharges.min_txn_inr` is a per-transaction threshold, so these are left out.
8. **Minimum ₹249 fee** on rent and on third-party-app education payments. The schema has no minimum-fee field, so only the 1% is stored (the label says "min ₹249").
9. **Rule that you must pay the minimum due:** points for a cycle are reversed if the Minimum Amount Due isn't paid by the due date.
10. **Redemption fee:** ₹99 + GST per redemption. It isn't netted out of `point_value_inr`.

## Interpretations
- **Earn rates** follow the rules effective 18 Jun 2026: 10X = 10 pts/₹200, 3X = 3 pts/₹200, 1X = 1 pt/₹200.
- **Dining** = MCC 5812/5813/5814. **Travel** = MCC 3000–3350, 3501–3853, 7011, 4511, 4722, 4723, listed one by one as the bank states them.
- **Utilities** (1X) uses the MITC "Utility" MCC list 4814, 4816, 4899, 4900. That list is given for fees, and I applied it to the product page's "Utility bill payments".
- **Insurance** (1X): the bank gives words only, mapped with the standard table to 6300 and 5960.
- **Reward exclusions:** fuel = 5172, 5541, 5542, 5983 (MITC list). The bank says "EMI transactions, cash withdrawals", mapped with the standard table to 6010, 6011, 6012, 6051. EMI conversion is not an MCC, so it isn't fully captured.
- **Education surcharge** applies only "through third-party apps". MCCs can't tell those apart from direct payments, so the 1% is applied to all education MCCs (8211/8220/8241/8244/8249/8299). That may overstate the fee for direct payments.
- **Fuel waiver:** 1% on transactions of ₹200–₹5,000, up to ₹200 per statement cycle (MITC; the product page says "every month").
- **`point_value_inr`:** ₹0.25 per point, per the product page ("1 Reward point = ₹0.25", redeemed through "pay with points" on any online purchase). The route key is `pay_with_points`.
- **Fees:** joining and annual fee are Nil (MITC). There's no waiver condition, so `waiver_spend_inr` is omitted. Image-personalised cards cost ₹499 + GST a year, and that isn't modelled.
- **Forex markup:** 0% (MITC: "Markup Charges on Foreign currency transactions: NIL").
- **Left out as one-off or time-limited offers:** the ₹500 welcome voucher (spend ₹5,000 in 30 days), 5% cashback up to ₹1,000 on the first EMI, the UPI-activation cashback, 25% off movies up to ₹100 a month, and railway lounge access.
- **No milestones** are published. The ₹20,000 monthly spend only unlocks lounge access, which has no ₹ value.
- **Merchants file** is `[]`: no earn rule references a merchant.
