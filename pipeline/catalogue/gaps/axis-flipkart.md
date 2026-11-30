# Gaps: axis-flipkart (Flipkart Axis Bank Credit Card), verified 2026-11-30

Sources used (all official Axis Bank; axisbank.com now 301-redirects to axis.bank.in):
- Product page: https://www.axis.bank.in/cards/credit-card/flipkart-axisbank-credit-card (fees, waiver, surcharges, fuel waiver, forex)
- Cashback T&C: https://www.axis.bank.in/docs/default-source/default-document-library/cashback-tncs---final.pdf (rates, caps, exclusions, ₹100 minimum)
- Preferred merchants (image-only PDF, read visually): https://www.axis.bank.in/docs/default-source/default-document-library/flipkart-axis-bank-credit-card-preferred-merchants.pdf
- Revision T&C (20 Jun 2025): https://www.axis.bank.in/docs/default-source/default-document-library/terms-and-conditions-flipkart-axis-bank-credit-card.pdf
- Generic revision (28 Aug 2026): https://campaign.axis.bank.in/generic/terms-and-conditions-generic-all.pdf
- 2019 launch press release: https://www.axis.bank.in/docs/default-source/default-document-library/press-release/2019/july/flipkart-axis-bank-launch-co-branded-credit-card-powered-by-mastercard.pdf

## Not verified / left out
1. **Network**: the product page and T&Cs don't name a network. The only official statement is the July 2019
   press release ("powered by Mastercard"), so `networks: ["mastercard"]`. Newer cards may be issued on another
   network; re-check if Axis publishes it. Not RuPay, so no credit-on-UPI.
2. **Toll/bridge/road fees** excluded from cashback since 28-08-2026 (generic revision PDF). No MCC in our
   standard table (likely 4784). Not added to `reward_excluded_mcc`.
3. **Gift cards** (on Flipkart/Myntra, and "Gift Card" category from 28-08-2026), **gold in any form**, **EMI**
   and post-facto EMI conversions earn no cashback. Not modellable by MCC beyond 5944 (jewellery).
4. **Education fee**: 1% only on education payments "via third party apps". Can't tell by MCC, so no surcharge entry.
5. **Online skill-based gaming fee**: 1% on cumulative ≥₹10,000 per cycle. No MCC in our standard table; left out.
6. **Cable/streaming (4899)**: bank says "Utility & Telecom"; mapped only utilities 4900 + telecom 4814. 4899 not added.
7. **Flipkart Health** is excluded from the 5% Flipkart rate; the `flipkart` merchant can't express that.
8. **Swiggy 4%** applies only to Swiggy food delivery, not Instamart/Genie etc. The `swiggy` merchant can't express that.
9. Accelerated cashback (7.5/5/4%) is by merchant MID; bank says it isn't liable if a transaction doesn't qualify.
10. Dining Delights / Wednesday Delight / welcome vouchers / Cleartrip limited-period voucher: offers, left out.

## Interpretations
- Exclusion words (T&C PDF + 2025 revision) mapped with the standard table: utilities 4900, telecom 4814,
  education 8211/8220/8241/8244/8249/8299, rent 6513, wallet load 6540, government 9211/9222/9311/9399/9402,
  insurance 6300/5960, gold & jewellery 5944, fuel 5541/5542/5983, financial institutions + cash advances
  6010/6011/6012/6051.
- `milestone_excluded_mcc` = rent 6513 + wallet 6540: the card has no milestones, and the engine uses this list
  for fee-waiver spend, which the bank says excludes only rent and wallet loads.
- Caps are per **statement quarter** (quarter ends on the statement date, e.g. 16 Mar–15 Jun); schema only has
  `quarter`, which the engine may treat as calendar quarter. Separate ₹4,000 caps for Myntra, Flipkart, Cleartrip.
  4% preferred and 1% are uncapped ("unlimited").
- Cashback is rounded down per transaction (₹11.8 → ₹11); not representable.
- Utility/wallet/fuel fees are on **cumulative** spend per statement cycle (≥₹25,000 / ≥₹10,000 / ≥₹50,000);
  modelled as `min_txn_inr`, which only approximates cumulative thresholds.
- Fuel surcharge waiver: 1% on ₹400–₹4,000 transactions, max ₹400 per statement cycle; no cashback on fuel.
- Foreign currency fee 3.5%; DCC markup also 3.5% (from 28-08-2026). Fees exclude GST.

Gap count: 10
