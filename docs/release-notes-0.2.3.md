# Clutch 0.2.3

A warning when a card's limit is filling up, better reading of Kotak card statements, and new card data.

## Install

1. Download **clutch-0.2.3-arm64.apk** below (almost every phone from the last few years).
2. Open it and tap **Install**. It installs over 0.2.2 and keeps your data: no need to uninstall.
3. If Play Protect blocks it, follow `docs/install.md` (pause Play Protect while installing, then turn it back on).

## New

- **Card limit alert.** When 30% or more of a credit card's limit is in use, Clutch tells you how much, and that paying part of it before the statement date lowers what the statement shows. Clutch reads the limit from your card statement, or you can type it in: Cards → a card → Edit → **Credit limit**. It uses the "available limit" in your bank's card SMS and your last statement. It never reads bank account balances.
- **Kotak card statements** are read properly: card digits, billing date, minimum due, reward points, and the bill payment (no longer asked about as a refund). Payee names no longer include UPI reference numbers, so each shop is asked about only once.
- **Scapia** (Federal Bank, Visa and RuPay) added to the card data, so Clutch can suggest it if you travel a lot.
- **Milestone rewards now count for 7 more cards** (Amex MRCC and Platinum Travel, SBI Elite, HDFC Diners Black Metal, YES Essence, AU Altura Plus, Axis My Zone), so suggestions help you reach them.

## Known issues

- Statements from banks other than Kotak may still read wrongly. If one says "Nothing new" or "Couldn't read this file", send a debug report.
- Gmail is read when you open the app, not in the background.

## Reporting a problem

Settings → **Share debug report**, and say what you expected. It contains no amounts, card numbers or message text. For a bank SMS Clutch didn't read, also send that SMS with the numbers blacked out.
