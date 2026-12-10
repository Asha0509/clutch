# Clutch 0.2.2

Clutch now asks you about payments it isn't sure of, instead of guessing. Plus clearer imports and the PIN screen fix.

## Install

1. Download **clutch-0.2.2-arm64.apk** below (almost every phone from the last few years).
2. Open it and tap **Install**. It installs over 0.2.1 and keeps your data: no need to uninstall.
3. If Play Protect blocks it, follow `docs/install.md` (pause Play Protect while installing, then turn it back on).

## New

- **Check these payments.** When Clutch isn't sure about a payment, a card on Home and Spends asks you, for example: "Was ₹20,000 your credit card bill payment?", "Was this a refund?", "What were your 3 payments to Ravi?" (spending category, family or friend, or your own account). Until you answer, the payment is counted the most likely way and marked **Needs a check** in Transactions.
- **Answers are remembered.** Tell Clutch once what a payee is and it applies to all past and future payments to them.
- **Refunds are matched to their purchase** and count in the purchase's month. When more than one purchase fits, Clutch asks which.
- **Bank account statements** (withdrawal / deposit / balance PDFs) can now be imported. Clutch matches the account by its last 4 digits, or asks which account.

## Fixed

- **PIN screen** shows as many dots as your PIN has digits, and unlocks on the last digit.
- **Statement import** now shows progress and what was found ("12 payments added"), and says why a file couldn't be read.
- **SMS import** shows the total payments found, not just the new ones.
- Refund SMS now pick up the shop's name ("… from AMAZON").

## Known issues

- Statement PDFs are only tested on a few layouts. If one says "Nothing new" or "Couldn't read this file", send a debug report.
- Gmail is read when you open the app, not in the background.

## Reporting a problem

Settings → **Share debug report**, and say what you expected. It contains no amounts, card numbers or message text. For a bank SMS Clutch didn't read, also send that SMS with the numbers blacked out.
