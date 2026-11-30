# Gaps: amex-mrcc (American Express Membership Rewards Credit Card)

Sources used (all fetched 2026-11-30):
- Product page: https://www.americanexpress.com/in/credit-cards/membership-rewards-card/ (fees, earn rate, exclusions, bonuses, Gold Collection vouchers)
- Fee waiver T&C: https://www.americanexpress.com/content/dam/amex/en-in/benefits/MRCCSBFWTnCs.pdf (₹1,50,000 per card membership year)
- Schedule of Fees and Charges (updated 15 Nov 2026): https://www.americanexpress.com/content/dam/amex/in/legal-disclosures/Schedule-of-Fee-and-Charges.pdf (forex 3.50%, fuel and IRCTC convenience fees)
- Lending MITC: https://www.americanexpress.com/content/dam/amex/in/legal/mitc/Lending_MITC_English.pdf (same fees)
- MR terms (other cards): https://www.americanexpress.com/content/dam/amex/in/benefits/Membership_Rewards_Terms_Others.pdf (earn table, exclusions, redemption options)

Note: the product page says Amex is temporarily pausing new card applications in India.

## Not expressible in the schema
- **Monthly transaction bonus**: 1,000 bonus points for using the card 4 times on transactions of ₹1,500 or more in a calendar month (product page). Count-based, not spend-based: left out.
- **Welcome gift**: 4,000 points on paying the joining fee and spending ₹15,000 within the first 90 days. One-off: left out.
- **First-year renewal bonus**: 5,000 points on paying the first renewal fee (not given if the fee was waived). One-off: left out.
- **Monthly spend milestone** (₹20,000 in a calendar month → 1,000 points) is entered with `value_inr: null` because the bank states points, not rupees. It is enrolment-based (app/MYCA); from 15 Nov 2026 it counts by posting date, not purchase date.

## Not verified / left out
- **Statement credit value per point** ("Cover Card charges with Points", min 1,000 points): MR terms say the credit uses "the applicable conversion ratio" but never state it. No `statement_credit` key.
- **Fuel convenience fee**: 0% at HPCL below ₹5,000, 1% at HPCL from ₹5,000, 1% (min ₹10) at BPCL/IOCL, 2.5% (min ₹10) at other oil companies. Depends on the oil company, which MCC can't tell apart (all are 5541/5542), so no surcharge entry. No `fuel_waiver` either: the card earns nothing on fuel and the HPCL "waiver" is a 0% fee, not a refund.
- **IRCTC railway ticket fee**: 1.8% (min ₹10) only when booked on the internet via IRCTC. Merchant-specific, so no MCC surcharge.
- **min_txn_inr, reward caps**: none stated on any official page.
- Rent, wallet loads, education, government: no exclusion or surcharge stated for this card, so nothing entered.

## Interpretations
- Reward exclusions are stated in words ("Fuel, Insurance, Utilities, Cash Transactions and EMI conversion at Point of Sale"). Mapped with the standard table: fuel 5541,5542,5983 · insurance 6300,5960 · utilities 4900 · cash/quasi-cash 6010,6011,6012,6051. Merchant EMI (no points) can't be told apart by MCC. Telecom still earns (MR terms table for this card).
- `point_value_inr.vouchers = 0.3333`: from the Gold Collection, which lists Amazon/Flipkart/Reliance Digital vouchers at ₹8,000 for 24,000 points and ₹6,000 for 18,000 points (both ₹1/3 per point). I used the lowest-value listed brand. Higher brands: Taj ₹14,000/24,000 (≈0.583), Shoppers Stop ₹10,000/24,000 (≈0.417). These values only apply when you redeem 18,000 or 24,000 points at once.
- Fee source = product page (states ₹1,000 first year, ₹4,500 renewal, waiver at ₹1,50,000). The waiver PDF confirms ₹1,50,000 per card membership year, counted by posting date.
- `milestone_excluded_mcc` left empty: the waiver PDF excludes cash advances, fees and reversals, and the monthly milestone terms don't list MCC exclusions.
