# sbi-cashback: gaps and interpretations (verified 2026-11-30)

Sources used (all sbicard.com):
- Product page: https://www.sbicard.com/en/personal/credit-cards/rewards/cashback-sbi-card.page
  (body is JS-rendered; content read from its data file
  https://www.sbicard.com/json/templatedata/product/card/data/en/personal/cashback-sbi-card.json).
  Fee ₹999 + taxes joining/renewal, renewal reversed on annual spends >= ₹2,00,000.
- MITC: https://www.sbicard.com/en/most-important-terms-and-conditions.page (fee table row for CASHBACK SBI Card,
  forex 3.5%, rent/utility/education/wallet/transport/fuel fees).
- Revision letter (w.e.f. 1 Apr 2026): https://www.sbicard.com/sbi-card-en/assets/docs/pdf/cashback-revised.pdf
- FAQ: https://www.sbicard.com/en/faq/cashback-sbi-card-faq.page (caps ₹2,000 online + ₹2,000 offline, ₹4,000 total)
- T&C ekit: https://www.sbicard.com/sbi-card-en/assets/docs/pdf/ekit-tncs/cashback-tnc-ekit.pdf
  (clause 11: MCC exclusion table, min ₹100, fuel waiver 13.1).
- Tried and failed: https://www.sbicard.com/en/personal/credit-cards/shopping/cashback-sbi-card.page (404).
- Ignored: https://www.sbicard.com/sbi-card-en/assets/docs/pdf/cashback-tnc-booklet.pdf (older; no gaming/toll/government exclusions).

## Interpretations
- Online vs offline: T&C 11.1(c) says online = network online indicator; "any transaction not categorized as
  online would be termed as offline". Modelled as `channels: [online]` 5% then default 1%. No channel-specific
  rule for UPI: card is Visa-only so credit-on-UPI does not apply.
- Caps: two separate ₹2,000 per-statement-cycle caps (online, offline). Their sum equals the stated ₹4,000
  aggregate, so no third cap is modelled.
- `reward_excluded_mcc` copied verbatim from the ekit MCC table (fuel, wallet, rental, jewellery, school &
  education, utility, insurance, gift shops, railways, quasi-cash, digital gaming, tolls, government). No word-to-MCC mapping was needed.
- Wallet fee "exceeding ₹1,000" stored as `min_txn_inr: 1000` (boundary: exactly ₹1,000 should NOT be charged).
- Transport fee (MCC 4111, 4784, 4131, 1% on a transaction "exceeding Rs. 30,000") takes effect on 1 Dec 2026, the day
  after verification. It is included as a standing rule. Same "exceeding" boundary note as above.
- Network: only Visa is confirmed (Visa PayWave on product page; agreement says "Visa symbol ... on the face of the Card").

## Gaps (not in record)
1. Rent fee is a flat ₹199 per transaction (MCC 6513), not a percentage. The schema only supports `pct`, so it is left out.
2. Utility fee: 1% only when total utility payments (MCC 4900) in a billing cycle exceed ₹50,000. This is a cycle-aggregate
   threshold, not per-transaction, so it is left out.
3. Education fee: 1% only when paid via third-party apps (CRED, Cheq, MobiKwik), not direct to school. It cannot be told apart
   by MCC (8211, 8220, 8241, 8244, 8249, 8299), so it is left out.
4. Fuel fee (w.e.f. 1 Dec 2026): 1% on all fuel spend if fuel total in a cycle exceeds ₹50,000. Cycle-aggregate, left out.
5. Cashback also excludes Merchant EMI / Flexipay EMI, balance transfers, cash advances, fees, disputed transactions and
   Standing Instruction payments on SBI Card platforms. These are not MCC-based, so they are not modelled.
6. `milestone_excluded_mcc`: no official statement of which spends count toward the ₹2 lakh renewal-fee waiver.
7. Whether a RuPay variant exists: the T&C mentions "Card Networks (VISA, Rupay. Etc.)" generically. No official page
   confirms a RuPay CASHBACK SBI Card, so networks = ["visa"] only.
