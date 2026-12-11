# Google verification for Gmail (gmail-plan step 8)

**Why:** until Google approves, at most 100 people can ever connect Gmail, and each sees "Google hasn't verified this app". `gmail.readonly` is a
*restricted* scope, so approval takes a review of the app (Google's estimate: about 6 weeks) and maybe a yearly security check (below).
Start before outside users reach about 100.

**Who:** the founder submits from the Clutch Google account. Claude Code prepared everything below; fill in the two `[…]` items.

## 1. What has to exist first

| Item | Where | Status |
|---|---|---|
| Home page that says what Clutch does and links the privacy policy | `docs/site/index.html` → GitHub Pages | ready to publish |
| Privacy policy with a Gmail section and Google's "Limited Use" sentence | `docs/site/privacy.html` → GitHub Pages | ready to publish |
| Both on a domain you own, verified in Google Search Console | e.g. `asha0509.github.io` (verify with the HTML-file method) or a bought domain | you |
| Support and developer contact email | the Clutch Google account | [fill in] |
| App logo 120×120 PNG | `app/assets` launcher icon, exported by Antigravity | ask AG |
| Demo video (YouTube, unlisted) | script in §4 | you record |

Publishing the two pages makes them public: they contain no personal data, but check them before pushing.

## 2. Consent screen fields (Google Cloud → APIs & Services → OAuth consent screen)

- **App name:** Clutch
- **User type:** External · **Publishing status:** In production (not Testing: Testing permission lapses after 7 days)
- **Home page:** `https://[your domain]/` · **Privacy policy:** `https://[your domain]/privacy.html`
- **Authorized domains:** your domain
- **Scopes:** only `https://www.googleapis.com/auth/gmail.readonly`
- **Android client:** package `in.clutchapp.clutch`, SHA-1 of the release key (`keytool -list -v -keystore <your keystore>`; never upload the keystore)

## 3. Texts to paste

**App description (short):**
> Clutch tells Indian credit-card holders which of their own cards saves the most before they pay, and tracks their spending, bills and rewards.
> It runs on the phone. With the user's permission it reads bank alert and statement emails on the phone to record payments automatically.

**Why `gmail.readonly` (scope justification):**
> From January 2027 Indian banks no longer have to send SMS for card and UPI payments of ₹500 and below, but must email an alert for every
> payment (Reserve Bank of India circular RBI/2026-27/167). Clutch needs to read these bank alert emails, and the monthly card statement PDFs
> attached to bank emails, to record the user's payments and statements. Clutch only requests messages from a fixed list of bank sender domains,
> only uses an email when Gmail's own authentication result shows DMARC passed for that bank domain, and reads them on the device. No email
> content, metadata or attachment is sent to any server; only parsed payment fields (amount, date, card, shop) are kept on the phone, in an
> encrypted database. `gmail.metadata` cannot read message bodies, and the alerts carry the amount and shop only in the body.
> The user can disconnect in Settings, which revokes the permission at Google.

**How the data is used (Limited Use):**
> Data from Gmail is used only to show the user their own payments, spending, bills and card rewards inside Clutch. It is not used for ads,
> not sold, not shared, and not read by people. Clutch's use and transfer of information received from Google APIs will adhere to the
> Google API Services User Data Policy, including the Limited Use requirements.

**Does data leave the device?** No. There is no server that receives Gmail data.

## 4. Demo video script (2–3 minutes, screen recording on a phone, English)

1. Open Clutch → Settings → Data sources. Say: "Clutch is a card-advice app for India. Gmail is optional."
2. Tap **Connect Gmail**. Show Google's screen with the app name, the scope "Read your email" and the account. Allow.
3. Show "Reading your bank emails…" and the payments that appear, each from a bank email.
4. Open one payment: amount, shop, card. Say: "Only bank emails are read, on the phone. Nothing is sent to us."
5. Settings → **Find statements in Gmail**: a statement is found and its payments added.
6. Settings → **Disconnect Gmail**. Then show myaccount.google.com → Security → Third-party connections: Clutch is gone.
7. Show the privacy policy page in a browser.

Use a test Gmail with a sample bank email; never show real card digits or amounts you don't want public.

## 5. Security assessment (CASA): ask Google

Google's restricted-scope page says a yearly third-party security assessment is needed when restricted data is stored on or passes through a
server; another page says it applies to all restricted-scope apps. Clutch has no server for Gmail data. When submitting, state that clearly and
ask whether an assessment is required. If it is: the lowest tier is a self-scan, the paid tiers cost money; decide then.

## 6. If Google says no

Gmail stays limited to 100 named test users. SMS and statement PDFs (shared or picked) keep working for everyone (gmail-plan "Keep PDFs and SMS
working as full alternatives").
