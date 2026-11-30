# Gaps: SimplyCLICK SBI Card (`sbi-simplyclick`)

Verified 2026-11-30. Sources used:
- Product page: https://www.sbicard.com/en/personal/credit-cards/simplyclick-sbi-card.page
  (the HTML is JS-rendered; its content was read from the page's own data file
  https://www.sbicard.com/json/templatedata/product/card/data/en/personal/simplyclick-sbi-card.json,
  referenced by the page's `data-path` attribute)
- Card T&C PDF: https://www.sbicard.com/sbi-card-en/assets/docs/pdf/SimplyClick-TnC.pdf
- MITC: https://www.sbicard.com/en/most-important-terms-and-conditions.page

## Not found / not modelled
1. **Cap on 10X partner points**: the current T&C caps only the 5X (other online) points at 10,000
   points per calendar month. No cap on 10X partner points was found on the product page or T&C,
   so none is set. Re-check if SBI publishes one.
2. **Milestone exclusions** (`milestone_excluded_mcc`): no list found. Milestones count "annual online
   spends" only; the schema has no channel field on milestones, so the online-only condition lives in
   the label only.
3. **Milestone period**: bank says "annual online spends" without saying card year or calendar year.
   Set to `year`; could be `fee_year`.
4. **Rent fee**: MITC says flat Rs.199 processing fee per rent transaction (MCC 6513). Schema
   surcharges are % only, so not modelled.
5. **Utility fee**: 1% on all utility payments (MCC 4900) if the cycle total exceeds Rs.50,000.
   Threshold is per billing cycle, not per transaction, so not modelled.
6. **Fuel fee (from 1 Dec 2026)**: 1% on all fuel spends if the cycle total exceeds Rs.50,000. Cycle
   aggregate, not modelled.
7. **Education fee**: 1% on MCC 8211/8220/8241/8244/8249/8299 only when paid via third-party apps (CRED,
   Cheq, MobiKwik); direct payments to schools are free. Can't be expressed by MCC, not modelled.
8. **Redemption route**: product page states "4 Reward Points = Re 1" without naming a route; T&C says
   points are redeemed against e-Gift Vouchers in the Rewards Catalogue. Stored as `vouchers: 0.25`.
   No statement-credit rate found for this card.
9. **min_txn_inr**: none stated.

## Interpretations
- "10X" / "5X" Reward Points: the product page gives the base rate as 1 Reward Point per Rs.100, and the
  T&C says spends over the 5X cap fall back to "1 Reward Point per Rs.100". Modelled 10X = 10 points per
  Rs.100 and 5X = 5 points per Rs.100.
- 5X cap "10,000 Reward Points per calendar month" read as total points earned at 5X (`limit_points`
  10000), after which the base rate applies (matches the engine's over-cap behaviour).
- 10X applies to "online spends with exclusive partners" -> rule matches partner merchants AND channel
  `online`. Offline partner spends fall through to the default rule. Affiliate-channel Cleartrip/Yatra
  bookings, and 10X on gift vouchers outside the GyFTR SimplyCLICK portal, don't earn 10X (can't be
  detected; label/gap only).
- Reward exclusions copied as MCCs from the T&C: wallet 6540/6541, cash/BT/Encash/Flexipay and offline
  fuel 5172/5541/5983/5542, rent 6513, government 9399/9311, digital gaming 5816/7993/7994.
  Note: T&C lists 5172 (petroleum products) with fuel; kept as written. T&C says "offline" fuel only.
  Cash advance / Flexipay / Encash are not MCC-based and are not otherwise modelled.
- Utility bills paid on the SBI Card website/app don't earn 5X (T&C). Not modelled (no merchant id for it).
- Wallet-load fee: MITC says "exceeding Rs.1000"; stored as `min_txn_inr: 1000`.
- Transport fee: MITC, effective 1 Dec 2026 (one day after verification): 1% on transactions exceeding
  Rs.30,000 at MCC 4111/4784/4131. Included as a surcharge.
- Fuel waiver: product page says max Rs.100 "per statement cycle"; T&C PDF says "per month". Used the
  product page (`max_per_cycle_inr: 100`), txn range Rs.500 to Rs.3,000.
- Networks: product page says the card works wherever Visa / Mastercard is accepted -> `visa`, `mastercard`.
- Joining fee: product page "Annual Fee: Rs. 499" (first year) and renewal Rs.499 from year two.
- Merchant categories in `merchants/sbi-simplyclick.json` are our labels: IGP and GyFTR -> `other`,
  Tata CLiQ -> `fashion`.
- Left out as offers/one-offs: Rs.500 Amazon gift card welcome benefit.
