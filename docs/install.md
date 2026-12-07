# Installing Clutch (beta APK)

Download from https://github.com/Asha0509/clutch-releases/releases (latest).

## Which file?

| File | What you get | Installs? |
|---|---|---|
| `clutch-<ver>-lite-arm64.apk` | Everything except automatic bank-SMS tracking and the checkout bubble. Add cards by hand, import statement PDFs, get suggestions, scan & pay. | **Yes, normally.** If Android says "unknown app", tap *Install anyway*. |
| `clutch-<ver>-arm64.apk` (full) | Also reads bank SMS to record payments automatically, plus the checkout helper. | Play Protect usually **blocks** it (see below). |

`armv7` files are only for very old phones. Lite and Full are the same app: you can install Full over Lite later and keep your data.

## Why Play Protect blocks the full APK

In India, Google Play Protect blocks apps installed outside the Play Store if they ask to read SMS or use
Accessibility, because scam apps use those to steal OTPs. Clutch reads bank SMS only on your phone, never
sends them anywhere and never reads OTPs, but Play Protect can't tell the difference.

## Installing the full APK anyway

Option 1 (phone only):
1. Open **Play Store** → tap your profile picture → **Play Protect** → ⚙️ (top right).
2. Turn off **Scan apps with Play Protect**.
3. Install the Clutch APK.
4. Go back and turn **Scan apps with Play Protect** on again.
5. Android 13+: open **Settings → Apps → Clutch → ⋮ → Allow restricted settings** before allowing SMS.

Option 2 (from a laptop): enable USB debugging, then `adb install -r clutch-<ver>-arm64.apk`.

Updates of the full APK need the same steps each time.
