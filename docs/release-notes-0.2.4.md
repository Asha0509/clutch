# Clutch: tester guide (version 0.2.4)

**What Clutch is.** If you have more than one credit card, each one pays different rewards at different shops, with limits, exclusions,
milestones and fee waivers that banks keep changing. Clutch is an Android app that tells you, **before you pay**, which of your own cards,
debit cards or UPI accounts saves you the most, in rupees, and why. After you pay, it keeps track of your spending, bills, reward points
and card benefits for you.

**Your data stays on your phone.** Clutch never moves money and never asks for full card numbers, CVV, PIN or bank logins.

**What we're asking.** Use Clutch for **14 days** as you normally shop, and give **1 minute of feedback a day**. This page has everything
you need; it takes about 5 minutes to read.

## 1. Install (Android only)

1. Download **clutch-0.2.4-arm64.apk** below. (`armv7` is only for very old phones.)
2. Google Play Protect will likely block it: Clutch reads bank SMS, and Play Protect blocks every app installed from outside the Play Store that does.
   **Play Store → your profile photo → Play Protect → ⚙️ → turn off "Scan apps with Play Protect"** → open the APK → **Install** →
   **turn the scan back on**.
3. If Android won't let you allow SMS: **Settings → Apps → Clutch → ⋮ (top right) → Allow restricted settings**, then try again in Clutch.

## 2. Set up (5 minutes)

1. **Add your cards**: bank, card name, last 4 digits only. Add your **bank accounts** too (for UPI and debit cards).
2. **Allow bank SMS** when asked. Clutch imports the last 180 days and finds your past payments. You can say no and add payments by hand.
3. **Connect Gmail** (Settings → Data sources), optional but important: from January banks may stop SMS for payments of ₹500 and below,
   but must still email them. **Send me your Gmail address before you connect: I have to add it to the test list first, or Gmail won't connect.**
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
2. **Settings → Share debug report** → send it to me (no amounts, card numbers or message text).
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

## Known limits

- Statement PDFs are read best for Kotak so far. If a statement says "Couldn't read this file", send the debug report; that's how we add
  your bank.
- Gmail connects only after you've sent me your Gmail address and I've added it to the test list.
- How long points last is known for 8 cards so far; others show nothing yet.
- Not on the Play Store yet, which is why Play Protect warns during install.

---

**Only for people who used an earlier version:** install over it, don't uninstall (that deletes your data). New in 0.2.4: payments
from bank SMS and email are recorded even when Clutch is closed; statements can be found in Gmail; savings coach; how long each card's
points last; screenshots allowed by default.
