# UPI handoff: test checklist

Clutch never moves money. "Pay in UPI app" opens the user's UPI app with the payee filled in, via
`url_launcher` (`app/lib/data/platform/upi_handoff.dart`):

What is sent (since 2026-12-08, not released yet):

| Scanned QR | Link |
|---|---|
| Has an amount (billing machine), unchanged by the user | The QR exactly as printed, with its order reference and signature |
| No amount (shop sticker) | The QR's fields + the amount, without `sign` and `mode` |
| Has an amount, user changed it | Plain payment to the same payee, without the bill reference |
| "Open without amount" | The QR exactly as printed; the user types the amount |

Spaces are encoded as `%20`, never `+` (some apps show a literal `+`). The manifest has a
`<queries>` entry for the `upi` scheme, which Android 11+ needs before an app can see UPI apps.

## Known risk
Since 2023, some apps reject an **unsigned** intent that carries an amount for a merchant payee
("payment declined for security reasons" or a similar message). Clutch can't see a refusal
inside another app, so the user needs "UPI app refused it?" → `openPayAppWithoutAmount(merchant)` (`ui` issue).

## Run on a real phone (`make run`)
For each app, scan (a) a shop's static merchant QR, (b) a friend's personal QR, (c) a QR with a
fixed amount. Then tap Pay in UPI app.

| App | Case | Opens? | Payee filled? | Amount filled? | Lets you pay? | Notes |
|---|---|---|---|---|---|---|
| GPay | merchant | | | | | |
| GPay | person | | | | | |
| GPay | fixed amount | | | | | |
| PhonePe | merchant | | | | | |
| PhonePe | person | | | | | |
| PhonePe | fixed amount | | | | | |
| Paytm | merchant | | | | | |
| Paytm | person | | | | | |
| Paytm | fixed amount | | | | | |

Also note: does Android show an app chooser when several UPI apps are installed? Does each app
return to Clutch after paying (back button / auto)?

Results: _not yet run (no Android SDK in WSL; needs the founder's phone)._
