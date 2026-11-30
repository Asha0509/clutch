# Gaps: hdfc-swiggy (Swiggy HDFC Bank Credit Card), verified 2026-11-30

Sources used (all official HDFC Bank; hdfcbank.com now 301-redirects to hdfc.bank.in):
- Product page: https://www.hdfc.bank.in/credit-cards/swiggy-hdfc-bank-credit-card
- Card T&C (published 18-09-2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/swiggy-hdfc-bank-credit-card/pdf/terms-and-conditions-swiggy-hdfc-bank-credit-card-18092026.pdf
- Combined MITC (updated 2 Sept 2026): https://www.hdfc.bank.in/content/dam/hdfcbankpws/in/en/personal-banking/discover-products/cards/credit-cards/personal-mitc/combined-mitc-02-sept-2026-swiggy.pdf
- FAQs: .../swiggy-hdfc-bank-credit-card/pdf/faqs-swiggy.pdf and .../pdf/faq-swiggy-migration-29-10-2026.pdf

## Product status
- The product page says HDFC "has started a phased transition of existing Swiggy HDFC Bank Credit Card
  holders to either Swiggy Ornge or Swiggy BLCK variants". The migration FAQ says the existing card
  "will be discontinued". This record may go stale; Ornge/BLCK need their own records.

## Not found / not modelled
1. **Forex markup**: the MITC fee table's "Foreign Currency Transactions" cell for the Swiggy rows is
   empty (merged into an empty cell on page 6). No figure on the product page, T&C or FAQ. Omitted.
2. **Minimum ₹249 for the 10% Swiggy cashback** (T&C 4.1, w.e.f. 21 Apr 2026). The schema only has a
   card-level `min_txn_inr` (set to 100, which applies to the 5% and 1% tiers). The engine will
   over-credit Swiggy orders of ₹100–₹248. Needs a per-rule minimum in the schema.
3. **5% online tier is merchant + MCC gated**: T&C Table 1.2 lists MCCs per category (apparels,
   electronics, department stores, home decor, pharmacies, personal care, entertainment, local cabs,
   pet stores, discount stores) but says "Only select merchants mapped under the MCCs listed in Table 1.2
   are eligible" and the full merchant list is not published. Only merchants the T&C names explicitly
   are modelled: Amazon, Flipkart, Meesho, Ajio (MCC 5399/5411), Ola/ANI Technologies, Uber (local
   cabs), Cleartrip (by merchant name, statements from 17 Apr 2026). Other eligible merchants
   (e.g. Myntra, Nykaa, Croma appear only in worked examples, not as stated eligibility) fall to 1%.
   "Zoom" in the local-cabs row is ambiguous and was skipped.
4. **Gift cards, Smartpay, SmartBuy portal, Swiggy Money wallet, Swiggy Liquor/Minis** are excluded
   from cashback but have no MCC in the standard table. Not modelled.
5. **Fuel surcharge waiver**: set `null`. The MITC fee table's fuel-surcharge cell for the Swiggy rows
   is merged with the "Fuel Surcharge waiver Not Applicable" cell of the Business Program row above
   (pdfplumber reports it as merged). Interpretation, not an explicit Swiggy-row statement.
6. **Education fee** (1% on education paid via third-party apps like CRED/NoBroker, MITC t.) is
   channel-dependent, not MCC-dependent; not modelled.
7. **Online skill-based gaming fee** (1% above ₹10,000/month) has no MCC in the standard table; not modelled.
8. Fee caps (₹4,999 per transaction / month) on rent, fuel, utility and wallet fees are not modelled.

## Interpretations
- MITC fee thresholds for utilities (₹50,000) and wallet loads (₹10,000) are **per calendar month
  aggregate**; modelled as per-transaction `min_txn_inr`, so the engine under-counts fees when
  several smaller payments cross the monthly threshold. Fuel fee is "transaction exceeding ₹15,000"
  (strictly above), modelled as `min_txn_inr: 15000`.
- Word exclusions mapped with the standard table: fuel 5541/5542/5983, rent 6513, wallet 6540,
  government 9211/9222/9311/9399/9402, jewellery 5944, EMI/cash advance 6010/6011/6012/6051.
  Utilities fee → 4900. Purchase of foreign currency/traveller's cheques covered by 6051.
- Networks: T&C 4.2.1 "offered only under Mastercard World platform currently".
- Caps "Rs.1500 per billing cycle" etc. → `statement_cycle`. Three separate caps (10%, 5%, 1% tiers).
- Fee: ₹500 joining and renewal (excl. GST), waived on ₹2,00,000 annual spend (excl. cash on call,
  balance transfer, cash withdrawal). Source: T&C 3.1, product page, MITC table.
- Cleartrip instant discounts (20% hotels / 6.35% flights, coupon CTSWHDFC) are a limited-period offer: left out.
- Cashback card: no `point_value_inr` (cashback is posted as statement credit).
