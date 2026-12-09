# Clutch 0.2.1

Fixes from the first team test, Gmail import, and the screen changes you asked for.

## Install

1. Download **clutch-0.2.1-arm64.apk** below (almost every phone from the last few years).
2. Open it and tap **Install**. It installs over 0.2.0 and keeps your data: no need to uninstall.
3. If Play Protect blocks it, follow `docs/install.md` (pause Play Protect while installing, then turn it back on).
4. Open Clutch once and wait about a minute: it catches up on your bank SMS by itself.

## Fixed

- **SMS not importing on new installs.** If setup was skipped, SMS was allowed later, or the first import was interrupted, Clutch never read any SMS. It now finishes or resumes the import on its own, and it's faster on phones with many messages.
- **Negative spending.** Card bill payments in a statement were counted as refunds, and "refund initiated" messages were counted twice. Both are fixed, and wrong entries already saved are removed on update. Spending never shows below ₹0.
- **Card bill payments counted as spending.** Paying your card bill from a bank account is now a transfer between your own accounts. It shows in Transactions marked "Card bill payment: not counted as spending".
- **Removing a card or account** now also removes its payments, statements and autopays.
- **SBI UPI messages** ("debited by 250.0 … trf to") are now read.
- **Billing and due days** can be any day 1–31 (was capped at 28). In short months, Clutch uses the month's last day.

## New

- **Gmail import** (Settings → Data sources → Gmail). Reads only emails from bank addresses, checked as genuinely sent by the bank, on your phone. Nothing is sent to us. Useful when a bank's SMS is missing or unclear; a payment that arrives by both SMS and email counts once. *Testers: your Gmail address must be added as a test user first; ask the founder.*
- **Your Clutch report** (Insights → Your Clutch report). One page showing what Clutch saved you and what to do next, shareable without card numbers.
- **Allow screenshots** (Settings → Privacy & security). Off by default. Turn it on to send screenshots with feedback, and off again after.
- **Lifetime-free cards** no longer ask for a renewal month.
- **Bank accounts** now need the last 4 digits of the account number (and of the debit card, if you have one), so bank SMS can be matched to the right account.
- Clearer wording: savings and rewards are marked as estimates, with a link to the privacy policy.

## Known issues

- **Statement PDFs** may say "Nothing new" or "Couldn't read this file": the reader isn't yet tuned to real bank layouts. Debit-card and bank-account statements aren't supported yet. If you try one, send a debug report (below).
- **Spends** shows ₹0 when refunds are higher than spending, without saying why yet. Coming in the next build.
- Gmail is read when you open the app, not in the background.

## Reporting a problem

Settings → **Share debug report**, and say what you expected. It contains no amounts, card numbers or message text. For a bank SMS Clutch didn't read, also send that SMS with the numbers blacked out.
