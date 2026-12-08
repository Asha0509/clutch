# Clutch internal beta: test plan (team, before the Play Store)

**Goal:** prove on real phones that Clutch works end to end, measure whether people actually use it, and fix what
breaks, before applying to the Play Store. Two weeks minimum, starting with v0.2.0.

Install: `docs/install.md`. Everyone installs the **full** APK (Play Protect paused during install).

## 0. Before you start (each tester, 5 min)

Send to the team group once:
- Phone model + Android version (Settings → About phone).
- Which banks/cards you hold (product names only, e.g. "HDFC Millennia". **Never** card numbers or last 4).
- Which UPI apps you use (GPay, PhonePe, Paytm, BHIM, bank app).

**Note:** Clutch blocks screenshots on purpose (privacy). To report a screen, describe it in words, or take a photo
of the screen with another phone **after covering any amounts or names you don't want to share**.

## 1. Day 1: setup checklist

Tick each, note anything odd. Expected result in brackets.

**Install and onboarding**
- [ ] Install works with Play Protect paused, re-enable it after. [App opens, onboarding starts]
- [ ] Onboarding: allow SMS. If Android says "restricted setting", follow the in-app walkthrough
      (App info → ⋮ → Allow restricted settings). [SMS allowed]
- [ ] 180-day SMS import. [Shows "found N transactions on M cards"; note N and M and roughly how long it took]
- [ ] Add each card: does the right card appear in the list? Anything missing → "Other card".
- [ ] Detected cards sheet offers cards found in SMS. Adding one moves its past transactions. [Spends update]
- [ ] Set PIN + biometric; set default card.

**Check the numbers against your bank app / last statement**
- [ ] Spends this month per card roughly match your bank app (refunds subtracted).
- [ ] Billing date and due date per card are correct.
- [ ] Milestone / fee-waiver progress looks right for cards that have one.
- [ ] Reward points estimate vs your last statement (write both numbers down).

## 2. Daily use (the real test)

Use Clutch **before every card/UPI payment** for two weeks. At least once each:

**Scan & pay (in a shop)**
- [ ] Scan a merchant QR. [Merchant name shown; suggestion updates as you type the amount]
- [ ] Tap Pay with each UPI app you have. Note for **each app**: does it open? is the payee filled? is the amount
      filled? can you pick a RuPay credit card there? did the payment go through?
- [ ] After paying: within ~5 min, "Paid with … saved ₹X" notification. [If not: did you get "Did you pay?" after 10 min?]
- [ ] "I'll tap my card" path: pay by card, check the SMS-matched payment appears.

**Online**
- [ ] "Shopping online?" from Home → pick store → amount → suggestion → Open store.
- [ ] Share a product link from Amazon/Flipkart to Clutch. [Store detected]
- [ ] Quick Settings tile and home-screen widget open the right screen; widget shows today's best card.
- [ ] (Optional) Checkout helper: turn it on, open a payment page on Amazon/Flipkart/Swiggy/Zomato/Myntra.
      [Small bubble with best card; note pages where it didn't appear or read the wrong amount]

**Statements**
- [ ] Share last month's statement PDF to Clutch, enter its password. [Totals and points match the PDF]
- [ ] **From 0.1.7:** for each points card, import **at least two statements in a row** (three is better). Accuracy is
      then worked out automatically from the points balance on each statement. [Debug report has an "Accuracy" line
      per card. No line = Clutch couldn't read the points balance on that bank's PDF: report the bank and card]
      Statements imported on 0.1.6 or older must be imported again: those versions didn't save the points balance
      per statement. Transactions are not duplicated.
- [ ] Note any month you redeemed points or got bonus points: those make the comparison look worse than it is.

**Background (leave the phone overnight)**
- [ ] Next morning: widget updated, any due-date alert arrived. If nothing ever arrives, check
      Settings → Apps → Clutch → Battery → "Unrestricted" and report your phone brand (Xiaomi/Oppo/Vivo/Samsung kill background jobs).
- [ ] Lock the phone and get a Clutch notification. [Lock screen hides amounts]

**Safety**
- [ ] Leave the app 30+ s, come back. [Asks for PIN/biometric]
- [ ] Export a backup (8+ character passphrase), restore it on a second phone or after "Delete all data".
      [All cards and payments back]
- [ ] Settings → check for update. [Says you're on the latest]

**Four questions that decide what we build next** (answers only; don't send statements or shop IDs)
- [ ] For each card: does the statement show reward points **next to each transaction**, or only a monthly total?
- [ ] Paying small shops by RuPay credit card on UPI: how many times did it work, how many times was it refused, and
      did those payments earn points?
- [ ] Would you share anonymous "this shop earned / didn't earn" facts? For nothing? For free Pro? Only for cash?

- [ ] If Clutch showed your bank had missed points worth ₹X, what is the smallest X that would make you pay ₹599 a year?
      Would you rather pay ₹79 a month, ₹199 a quarter or ₹599 a year?

**New in 0.2.0: look at each once**
- [ ] Card detail → "Spent so far": enter this year's spend from your bank app. [Milestone and fee progress change to match]
- [ ] After a payment, answer "Was this right?".
- [ ] Insights → bank updates. [Says why each one is shown to you]
- [ ] Spends → fixed and variable, EMIs. [The cards add up to the total]
- [ ] Import several statement PDFs at once. [Each one says which card it belongs to]
- [ ] Insights → cards worth getting; card detail → renewal. [Does the advice make sense to you?]

## 2b. Every evening: three questions (1 minute, in the group)

1. Did you pay for anything today without opening Clutch first? Why?
2. Did Clutch suggest a card you think was wrong? Which shop type, which card, and what would you have used?
3. Did anything confuse you, break or show a wrong number?

"Nothing today" is a useful answer. Amounts and shop names aren't needed.

## 3. Every Sunday: send three things (Settings)

1. **Share my pilot stats** (counts only).
2. **Debug report** (redacted: versions, card products, SMS counts, errors).
3. **Unparsed SMS report** (redacted bank SMS Clutch couldn't read; this is how new bank formats get added).

Plus a 3-line note: what annoyed you most, what was wrong, what you'd pay for.

## 4. How to report a bug

Post in the team group (or a GitHub issue if you have access) with:
- **What you did → what you expected → what happened**
- Phone + Android version, Clutch version (Settings → About)
- Severity: **P0** crash / data lost / wrong money shown · **P1** feature doesn't work · **P2** confusing or ugly
- Debug report attached

Never include card numbers, OTPs, full SMS text, or account numbers.

## 5. Exit criteria: ready for the Play Store when

| # | Criterion | Measured from |
|---|---|---|
| 1 | No open P0, no P1 older than 3 days | bug list |
| 2 | Every tester's bank SMS parsed ≥ 95% | debug report: read vs unparsed |
| 3 | Scan → UPI app → SMS confirmation works on GPay, PhonePe and Paytm | daily checklist |
| 4 | Predicted points within ±5% of the statement for every card with a statement | Day 1 + statement checks |
| 5 | Background alerts and widget refresh work on each phone brand tested | overnight checks |
| 6 | Most testers do **3+ checks a week** in week 2 (PLAN.md pass mark) | pilot stats |
| 7 | Backup → restore loses nothing | safety checks |

Criteria 1–5 and 7 are "does it work". Criterion 6 is "do people want it". If 1–5 pass but 6 fails, the product
needs rethinking before the Play Store, not more fixes.

## 6. What Claude Code does during the beta

- Triage reports daily: engine/data fixes here; UI fixes as `ui` issues for Antigravity.
- Add SMS templates from the unparsed reports; fix statement parsing per bank.
- Release 0.2.x builds as fixes land (team updates from the in-app update check).
- Each Sunday: a one-page summary of pilot stats, criteria status and open bugs, added to `docs/session.md`.
