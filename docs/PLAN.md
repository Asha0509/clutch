# Plan (short version)

Full plan with screens, engine parameters, scoring and data pipeline:
https://claude.ai/artifact/KQ3myGU3bDxnot8VKWmCSj

## Decisions

- ₹0 to run during the pilot: no backend. Engine on the phone, `catalogue.json` served from the public
  `clutch-data` GitHub repo, refreshed by a daily GitHub Actions crawl (free on public repos).
- Card pick = deterministic rules engine. Only one trained model in the MVP: merchant → category.
- A local open-weight LLM (Ollama, on the founder's laptop) turns bank pages/PDFs into structured JSON.
  Every change is approved by a person as a pull request. Every number must appear in its source text.
- Wedge: bank changes priced in ₹ for *your* spending + published accuracy (predicted vs statement).
- Pilot: 30 users via APK on GitHub Releases. Pass marks: 60% activation, 3+ checks/week, 15% D30.

## Scoring (per payment method)

value = offer + rewards + milestone + fee waiver − fees
- offer = min(offer % × amount, max discount), if valid today, min spend met, usage limit not used
- rewards = (rate × part under cap + base × part over cap) × ₹/point; 0 if the MCC is excluded
- milestone = full value if this payment crosses it, else value × amount/threshold × P(reach by pace)
- fees = MCC surcharges + forex markup − fuel surcharge waiver
- Filters first: credit-on-UPI only for RuPay credit, merchant payees, not NPCI-blocked categories
- Ties: more days to pay (only for pay-in-full users), then keep cap room on higher-earning cards
- Savings shown = winner value − default card value

## Build order (6 weeks to pilot)

1. Contract frozen, 10 cards hand-entered, app shell + design system
2–3. Pay moment end to end: Home, Scan, Pay, Confirm + engine with golden tests, 30 cards
4–5. Offers, Wallet, Card detail, Insights, Alerts, widget; crawler + extraction + PR checks
6. Categoriser, polish, pilot APK
