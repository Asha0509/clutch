# Catalogue gaps

Facts we could not verify from a bank's own page are left **out** of the catalogue. A wrong number at
a shop counter is worse than a missing one. Each card has its own detailed file:
`pipeline/catalogue/gaps/<card-id>.md`. That file lists the URLs tried, what's missing and every
interpretation the entry made.

Verified on 2026-11-30.

## Missing facts that change what users see

| Card | Gap | Effect today | How to close |
|---|---|---|---|
| idfc-first-millennia | **Network not stated** on any official page (UPI runs on a separate RuPay add-on) | `networks: []`; the user picks the network when adding the card | Confirm with the bank's helpline or a physical card |
| hdfc-millennia | Networks only appear on an old HDFC features page (visa, mastercard, diners) | Diners may no longer be issued | Re-check when HDFC updates its product page |
| axis-flipkart | Network only appears in a 2019 press release (Mastercard) | Newer cards may be on another network | Confirm with Axis |
| axis-ace | Network only appears in a press-release title (Visa) | n/a | Confirm with Axis |
| hdfc-swiggy | Forex markup is blank in the MITC table | No forex fee counted | Ask HDFC / wait for the MITC update |
| hdfc-millennia, hdfc-tata-neu-infinity | Forex markup read from a merged MITC table cell | Probably right (3.5% / 2%) | Re-read the next MITC version |
| amex-mrcc | No statement-credit value per point; only voucher values (≈ ₹0.33) | Points valued at the voucher rate | Amex terms page |
| icici-amazonpay | Earn rates differ for Prime and non-Prime; Prime rates are entered | Non-Prime users see 5% at Amazon instead of 3% | Needs a "Prime member" toggle (see below) |
| sbi-simplyclick | "10X/5X" written as multiples only; read as 10 and 5 points per ₹100 | Probably right | n/a |

## Card status

- **hdfc-swiggy**: HDFC is moving holders to Swiggy Ornge / BLCK and says this card will be discontinued.
  Add the new cards when their T&C are published.
- **amex-mrcc**: Amex has paused new card applications in India. Existing holders are unaffected.

## Rules the schema/engine can't express yet

These are bank rules we know about but can't model. Each is under-counted or over-counted today.

| Rule type | Cards | Today | Fix (engine + schema, additive) |
|---|---|---|---|
| Per-rule minimum spend (10% on Swiggy only from ₹249) | hdfc-swiggy | Shows 10% on ₹100–₹248 orders | `earn[].min_txn_inr` |
| A merchant-specific earn that beats an MCC exclusion (bills via Google Pay / Amazon Pay) | axis-ace, icici-amazonpay | Shows ₹0 instead of 5% / 2% | Check merchant rules before exclusions |
| Fees that start once a **cycle total** passes a threshold (utilities, fuel, wallet, gaming) | almost all | Only single payments above the threshold are charged | `surcharges[].cycle_threshold_inr` |
| Flat-rupee fees (₹199 on rent) | sbi-cashback, sbi-simplyclick | Not charged | `surcharges[].flat_inr` |
| Fee caps (1% up to ₹3,000) | hdfc-millennia, hdfc-swiggy | Uncapped above ₹3 lakh | `surcharges[].max_inr` |
| International spends: no rewards (ICICI) / 10X (IDFC) | icici-amazonpay, idfc-first-millennia | Base rate | `match.international` + `international_no_rewards` |
| Bonus for N transactions a month (Amex: 4 × ₹1,500) | amex-mrcc | Not counted | A transaction-count milestone type |
| Per-payment tiers (UPI 1X up to ₹2,000, 3X above) | idfc-first-millennia | No UPI rule | `earn[].tiers` |
| Caps on the cardholder's **statement quarter** | axis-flipkart | Uses the calendar quarter | `period: statement_quarter` |
| Brand rate limited to one of its MCCs (Uber 5% only on 4121) | hdfc-millennia | 5% on all Uber spends | `match.merchants` + `match.mccs` both required |
| Context the MCC can't show (education via CRED, SmartBuy, gift cards, EMI, tolls) | most | Ignored | Needs channel/partner data, not MCCs |
| Thresholds that are strictly "above" (fee only over ₹1,000) | sbi-* | Engine uses ≥, so a payment of exactly ₹1,000 is charged | Off by one payment at one amount; low priority |

## Shared tables

- `pipeline/catalogue/upi_credit_blocked.json`: Annexure F of the NPCI UPI Consolidated Circular
  (18 Sep 2026), "RuPay Credit Card on UPI" column. P2P and P2PM are blocked separately (§25.4);
  the engine blocks every person payee.
- `pipeline/catalogue/mcc_categories.json`: **Clutch's own labels** for standard ISO 18245 merchant
  codes. This is not a bank fact; review it quarterly.
- `pipeline/catalogue/merchants.json`: brand ids used by the earn rules. **No UPI handles or MCCs
  yet**: we haven't verified any. A known store is found by name until we have them.

## Found during source verification (2026-11-30)

Ten independent checkers re-read every cited source and found **0 mismatches**. Their notes:

- **Rounding** (now modelled): SBI Cashback and ICICI Amazon Pay credit whole rupees per
  transaction, rounded down (`reward_rounding: rupee_down`). Other banks don't say how they round.
- **MCC 6012** was dropped from mapped "cash" exclusions: it covers financial institutions
  generally, not just cash advances. It stays on sbi-cashback, where the bank lists it by code.
- hdfc-millennia: networks set to unknown (`[]`). The only source was a stale features page.
- icici-amazonpay: the MITC fee table says 1.99% forex, but a footnote in the same MITC still says
  "currently 3.50%". We use the fee table.
- sbi-simplyclick: 10X only applies to payments in rupees; "online" depends on the acquirer's flag;
  fuel exclusion by MCC also blocks online fuel payments (the T&C says offline fuel only).
- sbi-cashback, sbi-simplyclick: the 3.5% Dynamic Currency Conversion fee isn't modelled.
- hdfc-swiggy: gift cards and groceries bought at the 5% merchants earn nothing (not modelled; overstates).
- hdfc-tata-neu-infinity: merchant EMI on partner brands earns 1.5%, not 5% (not modelled; overstates).
- idfc-first-millennia: the rent fee applies to domestic payments only.
- axis-flipkart: "Stoga by FITPASS" is on the 4% preferred list but not in the merchant table.
- axis-ace: tolls (MCC 4784) added to exclusions; gift cards have no MCC.
