# Clutch 0.2.4: tester guide

Clutch tells you which of **your own** cards or accounts to pay with, before you pay, and tracks spending, bills, rewards and card benefits
afterwards. Your spending stays on your phone; Clutch never moves money and never asks for card numbers, CVV, PIN or bank logins.

**The test: 14 days of normal use, plus 1 minute a day of feedback.** Read this once (5 minutes).

## 1. Install (Android only)

1. Download **clutch-0.2.4-arm64.apk** below. (`armv7` is only for very old phones.)
2. Google Play Protect will likely block it: Clutch reads bank SMS, and Play Protect blocks every sideloaded app that does.
   **Play Store → your profile photo → Play Protect → ⚙️ → turn off "Scan apps with Play Protect"** → open the APK → **Install** →
   **turn the scan back on**.
3. **Already have Clutch?** Install over it. Don't uninstall: that deletes your data.
4. If Android won't let you allow SMS: **Settings → Apps → Clutch → ⋮ (top right) → Allow restricted settings**, then try again in Clutch.

## 2. Set up (5 minutes)

1. **Add your cards**: bank, card name, last 4 digits only. Add your **bank accounts** too (for UPI and debit cards).
2. **Allow bank SMS** when asked. Clutch imports the last 180 days and finds your past payments. You can say no and add payments by hand.
3. **Connect Gmail** (Settings → Data sources), optional but important: from January banks may stop SMS for payments of ₹500 and below,
   but must still email them. **Send Asha the Gmail address first, so she can add you to the test list.**
4. Per card, check **billing day**, **renewal month** and, if you know it, **spent so far** this cycle (Cards → a card → Edit).

## 3. What to try

**Before you pay (the main thing)**
- **Scan** (middle button): scan a shop's UPI QR, type the amount. Clutch shows the best card or account, the ₹ you save and why, then
  opens your UPI app with the amount filled in. Pick the suggested card inside the UPI app.
- **Shopping online?** (Home): pick the store (Amazon, Swiggy…), enter the amount, see the best card. Also from the home-screen widget,
  the Quick Settings tile, or **Share → Clutch** from a shopping app.
- After paying, answer **"Was this suggestion right?"** when Clutch asks.

**After you pay (automatic)**
- Each bank SMS or email records the payment on the right card. "Paid with … · saved ₹X" appears even if Clutch was closed.
- **Check these payments** (Home): Clutch asks about payments it's unsure of (refund? card bill? family?). Answers are remembered.

**Cards**: due date and amount, billing cycle, spent this cycle, next milestone ("spend ₹X more by DATE"), fee waiver progress, reward
points and their value, how long points last, benefits you can still claim, card limit used.

**Spends**: by month, category and card; subscriptions and autopays; EMIs; highest and lowest expenses.

**Insights**
- **Bank updates**: what a bank changed, from when, and what it does to *you* in ₹ a year.
- **Money left on the table** and **Your Clutch report**: what you saved, and what you'd have saved with the best card each time.
- **How accurate is Clutch?**: import 2 card statements in a row (Settings → Statement PDF import, or **Find statements in Gmail**) and
  compare Clutch's points estimate with the bank's.
- **Savings coach**: after 3 months of history, where you spend above your own usual.
- **Cards worth getting**: cards that suit how you spend.

**Alerts**: bills due, statement ready, milestone close, fee coming, limit filling up, bank changes.

**Settings**: app lock (PIN or fingerprint), encrypted backup, **Allow screenshots** (on, so you can send screenshots), delete all data.

## 4. Feedback we need

**Every evening (1 minute, in the group):**
1. Did you pay for something without checking Clutch first? Why?
2. Did Clutch suggest a card you think was wrong? Shop type, suggested card, the card you'd use.
3. Anything confusing, broken or a wrong number? A screenshot helps.

"Nothing today" is a useful answer.

**On day 7 and day 14:**
1. **Settings → Share my pilot stats** → paste in the group (counts only, no amounts or shops).
2. **Settings → Share debug report** → send to Asha (no amounts, card numbers or message text).
3. **Settings → Unparsed SMS report** → send if it lists anything (digits and names are masked).
4. Screenshot of **Insights → Your Clutch report**, if you're OK sharing the totals.

**On day 14, five answers:**
1. Would you keep using Clutch? Why or why not?
2. The one feature you'd miss most, and the one you never used.
3. Would you pay **₹599 a year** (or ₹79 a month) for it? Yes / maybe / no, and what would make it a yes.
4. Did any suggestion change which card you used? Roughly how often?
5. Anything you'd never trust it with?

**A bug?** What you did → what you expected → what happened, plus a screenshot and the debug report. Say if it's **serious**
(crash, data lost, wrong ₹ shown) or **minor**.

**Never send** full card numbers, OTPs, PINs, full SMS text or account numbers.

## What's new since 0.2.3

- Bank email and SMS are read in the background, so payments appear without opening Clutch.
- Statements found in Gmail (12 months), password asked once per card.
- "Small payments may be missing" card for people without Gmail.
- Savings coach, and how long each card's points last (8 cards so far).
- Screenshots allowed by default for testing.

## Known issues

- Statements from banks other than Kotak may read wrongly: send the debug report if one says "Couldn't read this file".
- Gmail works only for addresses on the test list.
- Points expiry is known for 8 cards so far; others show nothing.
