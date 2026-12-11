# Clutch v1: product spec for the beta app

**Status:** source of truth for what we build. It replaces the "MVP" scope in PLAN.md.
**Who uses it:** the core team (1–5 people) on their own phones, from a signed APK.
**Bar:** a complete, working app on real data. The only thing that makes it a beta is that it isn't on the Play Store.

---

## 1. What Clutch does

1. **Before you pay**, it tells you which of your cards, bank accounts or net-banking options to use and why, whether you scan a QR or shop online.
2. **After you pay**, it records the payment automatically and updates spends, caps, milestones, points and benefits per card.
3. **Spends dashboard:** where your money goes across all credit and debit cards. By category, card and month, highest and lowest expenses, subscriptions, autopays.
4. **Per-card detail:** due date, billing date, spent this cycle, next milestone, points needed, rupees to spend to get them, benefits you hold, what you can claim soon, what you'd use most, annual fee date and waiver progress.
5. **Insights:** bank tie-ups and merchant discounts for your cards, bank policy changes that affect you (priced in ₹ for your spending), and recommendations.
6. **Bank rule changes flow into the logic.** When a bank changes a rule, the new version (with its effective date) updates milestones, rewards and recommendations automatically.

### 1.1 Core proposition: how the best card is chosen (founder, 2026-12-08)

**Clutch tells you the best card to pay with, from the cards you own, and gets better as you use it.**

1. **Does it work here?** Can this card or account be used for this purchase, and does this merchant code (MCC) count for its rewards?
2. **Does the price drop now?** An instant discount or offer on this purchase with this card.
3. **If no card lowers the price:** which card gives the most benefit: rewards, points and cashback, and the card closest to a
   milestone or fee waiver.
4. **If still equal:** the card with more days until its bill is due (billing and due dates), for people who pay in full.

Clutch tracks all of this for credit and debit cards: milestones, benefits, rewards, points, caps, billing and due dates.
From the person's own spending it also suggests **cards they don't have yet** (someone who travels a lot: flights, trains, lounges).

**How the steps combine:** everything is compared in rupees, so a ₹50 discount doesn't beat a payment that saves a ₹4,500 fee
(the founder's Amex example). An instant discount is named first in the reasons, because it is money off now.

### 1.2 Personal bank-updates feed (founder, 2026-12-08)

A feed of bank changes: "This bank changed this. Here is what it does to you." Ranked for each person, like a social feed.

- **Source:** the daily crawl of bank pages finds changes; a person checks each one before it is published. So "within a day or so", not live.
- **Order:** cards you hold first, then rupee effect on your spending, then how soon it starts, then your top categories. Opened and dismissed
  items adjust the order. All of this runs on the phone; no spending data leaves it.
- **Each item:** what changed, from when, the effect on you in ₹ a year, what to do, link to the bank's page.
- **How relevant it is to you (founder, 12-08):** every item says why it is shown, from facts, never a made-up score:
  "Affects you: you spent ₹8,000 on this card at fuel pumps in the last 90 days", "You hold this card but don't spend here", or "Not your card".
- **What it does to your money:** "About ₹1,460 a year less" or "more", and per month, with the payments behind it. An estimate from the last 90 days. Fees
  are in full. With too little history it says so and shows the rule only. It is the effect on your costs and rewards; Clutch doesn't read or predict the bank balance.
- **You can customise it (founder, 12-08):** choose banks, cards and topics (rewards, fees, lounges, offers, RBI/UPI rules), hide a topic or item, set the smallest
  ₹ effect worth a notification. Saved on the phone. A change that costs you money on a card you hold is always in the feed, even if its topic is hidden.
- **Plans (proposed):** Free: the full feed, with changes to your own cards marked. Plus: the ₹ effect on you, what to do, and personal ranking.

### 1.3 Spending analytics (founder, 2026-12-08)

- **Each card, each month:** total and split by category (groceries, food, travel, work...). Also one overall chart for all cards.
- **Fixed spending:** EMIs, subscriptions and autopays, with the card or account each one uses and the monthly total.
- **Variable spending:** everything else, and how it moves month to month.
- **EMIs:** shop or loan, monthly amount, instalments left, end date, card.
- Each payment counts once: an autopay that pays for a subscription or EMI isn't added twice.

### 1.4 Sign-in, usage analytics and admin (what is collected: founder approved 2026-12-08; the rest is our design)

**On hold (founder, 2026-12-08):** not in the 2-5 friends test, where nothing is sent to us. Supabase before about 25 outside users.

Today there is no account and no server, so the founder can't see who uses the app. Proposed:

- **Sign-in:** for the beta, just an email address (founder, 2026-12-08). It identifies testers but doesn't prove who they are, so nothing private may be shown from the server. Verified sign-in before public launch. The PIN/fingerprint stays as the lock on the phone.
- **Sent to our server:** email, opens, time in app, screens used, setup steps finished, suggestions shown and followed, "Was this right?" answers
  (the answer and reason only, not the store or card that the phone's debug report keeps), crashes (redacted, with app and Android version).
  With consent, shown before the first upload. Anything more needs a new yes.
- **Never sent:** transactions, amounts, shops, SMS, statements, last 4 digits, balances, PIN.
- **Admin (web page, founder only):** users and last seen, active per day and week, who stopped and where, feature use, errors by version. Also:
  approve bank changes for the feed (§1.2), and later Plus plans and support.
- **User rights:** see what is sent, turn analytics off, delete the account.
- **Must change with it:** SPEC §8 ("No server receives user data"), the onboarding line "Everything stays on your phone", settings text, and the pitch
  deck's "No account". New wording: "Your spending stays on your phone."

### 1.5 First setup (proposed 2026-12-08, not approved)

1. Email.
2. "Set up automatically" or "I'll add my cards myself".
3. Automatic: allow **SMS** (last 180 days), then optionally connect **Gmail** (statements from bank senders, up to 12 months). Each has its own
   consent and works without the other. Everything is read on the phone; no message or statement is sent to us.
4. Clutch shows what it found: "We found 4 cards". The user confirms each card's exact name, because SMS and statements may show only the bank and last 4.
5. Ask only for what is still missing: billing day, renewal month, "spent so far".

Statements are often password-protected: ask once per card, keep it encrypted on the phone. Gmail needs a Google project; public use needs Google's review. Plan: `gmail-plan.md` (payment alerts as well as statements).

### 1.6 Savings coach (founder, 2026-12-08; after 0.2.0)

Learns how the person spends and says what to cut, what to stop and what isn't worth it. Learning starts at install; advice unlocks when there is
enough evidence, **not after a number of days in the app**: someone who imports 180 days of SMS may unlock it on day one.

| Advice | Unlocks when (starting values, to tune on testers) |
|---|---|
| "You're paying for this subscription. Still using it?" | Charged at least twice. Clutch can't see use inside other apps, so it asks; "no" → how to cancel and ₹ a year saved |
| "Food delivery is ₹2,000 above your usual" | 3 full months of history and at least 80% of spend has a known category |
| "Cut this by ₹X a month to save ₹Y a year" | As above, and the category is variable and above the person's own normal in 2 of the last 3 months |
| "This EMI costs ₹X in interest and fees" | Amount, instalments left and interest rate or price are known. Show the cost and closing charges; the person decides |

- Until then: a progress line ("2 of 3 months learned"), never a guess.
- Compare people with themselves, not with others. Rent, health, education and insurance are never named as things to cut.
- At most 2 tips a month, each with its ₹ effect and the payments behind it. "Not useful" teaches it to stop.
- Runs on the phone with clear rules first. A trained model only if the rules prove too weak. No investment or loan advice.

## 2. What is and isn't possible, and what we do instead

| You asked for | Reality | What we build |
|---|---|---|
| Fetch transactions from the user's cards | Banks give no card API to apps like ours. Account Aggregator needs an RBI-regulated FIU or a licensed partner. | **Bank SMS reading on the phone** (primary). Every card and UPI payment triggers a bank SMS. Also: **statement PDF import** (shared from email or Downloads). Optional later: Gmail statement fetch (Google OAuth testing mode allows up to 100 named test users; consent expires every 7 days). |
| Log in through Clutch, all info in one place | No server needed for 1–5 users. Data stays on the phone. | Local profile + **PIN/biometric lock**, encrypted database, encrypted backup file you can save anywhere. "Sign in with Google" only if/when Gmail import is added. |
| "Clutch" as a payment option inside Amazon checkout | Only Amazon decides its payment options. | Four ways in while shopping: **Quick Settings tile**, **Share → Clutch** from any app, **home-screen widget**, and an opt-in **checkout helper** (Accessibility) that spots the amount on Amazon/Flipkart/Swiggy/Zomato/Myntra payment pages and shows a small bubble with the best card. |
| Clutch scanner that pays like GPay/PhonePe | Becoming a UPI app needs an NPCI-licensed bank/PSP partnership. | Clutch's own scanner reads the QR, shows the live suggestion as you type the amount, then opens your UPI app with payee and amount pre-filled. You pick the suggested card there. The bank SMS then confirms the payment automatically. |
| Read data from UPI apps / bank apps | Apps can't read other apps' data. | Bank SMS covers UPI debits, card spends, mandates and statements. |

**Play Protect note (sideloaded APK, India):** Google Play Protect's "enhanced fraud protection" blocks installs from outside the Play Store of any app that declares `READ_SMS`/`RECEIVE_SMS` or an Accessibility service, whatever the app does with them. Clutch declares both, so the APK is blocked by default. Plan: team members pause Play Protect scanning while installing (`docs/install.md`); a `lite` flavor without SMS and the checkout helper exists in the build but is not published; long term see §9.

**Android permission note (sideloaded APK):** Android 13+ blocks sideloaded apps from Accessibility, and Android 15+ also from SMS permissions, until the user opens **App info → ⋮ → Allow restricted settings**. Onboarding must walk the user through this with screenshots, and the app must work (manual mode) if they decline.

## 3. Data sources

1. **Bank SMS (primary).** A `SmsIngestor` on the phone reads only messages from financial sender IDs (e.g. `XX-HDFCBK`, `AX-SBICRD`, `JM-ICICIT`). Templates per bank parse:
   - card spend / refund / reversal (amount, merchant text, last 4, date, available limit)
   - UPI debit/credit from a bank account (amount, VPA/payee, ref no.)
   - statement generated (total due, minimum due, due date, statement date → **billing cycle**)
   - payment received, due reminders, **e-mandate / autopay** registration and debit notices, reward points (where the bank sends them)
   - On first run: import the last 180 days. Then live via an SMS broadcast receiver.
   - Raw SMS text is never stored. Store parsed fields + a hash for de-duplication. Unknown formats go to a local "unparsed" list the user can share (redacted) so we can add templates.
2. **Statement PDF import.** Share a statement PDF to Clutch, enter its password once per card (pattern saved encrypted). Gives the exact statement totals, reward points balance, and fills SMS gaps.
3. **Manual entry.** Any card, transaction, subscription or points balance can be added or corrected by hand.
4. **`catalogue.json` (public data).** Card rules (versioned with effective dates), benefits, offers, bank tie-ups, MCC tables, merchant table, policy changes. Fetched every 6h and on open, from the public `clutch-data` repo.

## 4. Payment flows

### 4.1 Scan & pay
Scan (own camera screen, torch, from-gallery) → merchant resolved (QR `pn`, `pa`, `mc`; merchant table; categoriser) → amount keypad → **suggestion updates as each digit is typed** (debounced 150 ms): best option + ₹ saved + 2-line reason, runner-up + reason, "why not" for the rest → **Pay** opens the UPI chooser with `upi://pay?pa&pn&am&cu=INR` (the card is chosen inside the UPI app) or **I'll tap my card** → when the matching bank SMS arrives (same amount, ±3 min), the payment is recorded and the user sees "Paid with HDFC Millennia · +₹125 saved". No match in 10 min → a one-tap "Did you pay?" notification.

### 4.2 Online (Amazon, Flipkart, Swiggy…)
Entry: Quick Settings tile, Share → Clutch, widget, in-app "Shopping online" button, or the checkout helper bubble. Pick/confirm the store, enter or auto-detect the amount → same suggestion, plus **net banking** and **debit card** options when a bank offer makes them better → "Open Amazon" (deep link back). The SMS confirms afterwards.

### 4.3 Payment methods compared
Every credit card, every debit card, every bank account's UPI, and net banking per bank. Credit-on-UPI only for RuPay credit cards linked to UPI, merchant payees, NPCI-allowed categories. Scoring as in PLAN.md, plus debit-card offers and net-banking offers.

## 5. Screens (information architecture)

Bottom bar: **Home · Spends · [Scan] · Cards · Insights**. Profile/settings from the avatar on Home.

| Screen | Contents |
|---|---|
| **Onboarding** | Value in 3 frames → privacy promise → PIN + biometric → **Add cards & accounts** (bank, card, last 4, network, billing day if known, "I pay in full") → **Connect data**: allow SMS (with the restricted-settings walkthrough), import 180 days, progress + "found 214 transactions on 4 cards" → set default card → Home |
| **Home** | Saved this month, today's best card per category, next milestone, top 2 alerts, "Shopping online?" button, recent payments |
| **Scan / Pay / Confirm** | §4.1 |
| **Shop online** | Store search, recent stores, amount, suggestion (§4.2) |
| **Spends (dashboard)** | Period switch (month/quarter/year/custom) · total spend · by category (all cards) · by card (credit and debit) · month-over-month · highest and lowest expenses · top merchants · **Subscriptions** (detected recurring, next charge, yearly cost, cancel tips) · **Autopays/mandates** (from SMS) · cash withdrawals · refunds |
| **Transactions** | Searchable list, filters (card, category, date, amount), edit category (teaches the categoriser), split, mark as personal/excluded |
| **Cards** | All credit + debit cards with due amount and due date |
| **Card detail** | Due date and amount · billing date · spent this cycle · statement history · **next milestone**: points or spend needed, "spend ₹X more by DATE", pace forecast · caps used · reward points (estimated + last statement) and ₹ value · **benefits you hold** (lounge, insurance, fuel waiver, movies, dining, golf…) with usage left · **claim soon** (e.g. "2 lounge visits left this quarter, reset 31 Dec", "milestone voucher unlocks at ₹1.5L") · **you'd use most** (benefits ranked by your spending) · annual fee date + waiver progress · rule changes for this card · edit |
| **Insights** | For your cards: **policy changes** (what changed, effective date, ₹/year impact, what to do) · **bank tie-ups & merchant discounts** (apps/stores giving offers on your cards, sorted by your spending there) · **recommendations** (move spend, keep/downgrade/close, a better card for your pattern, clearly labelled) · card checkup (₹ at risk) |
| **Alerts** | Due dates, statement ready, renewal fee, milestone close, points expiring, cap nearly used, policy change, autopay tomorrow, subscription price change |
| **Profile & settings** | Cards & accounts, data sources (SMS, statements), default card, pay-in-full, notifications, app lock, backup/restore, delete all data, catalogue version, unparsed SMS report, about |
| **Widgets** | 2×2, 4×2, 4×4 as in DESIGN.md |
| **Checkout helper bubble** | Small card over the shopping app: best card, ₹ saved, tap for details. Opt-in, per-app toggles. |

## 6. Engine scope (pure Dart, `clutch_engine`)

1. **SMS parsing** (`parsers/`): bank template registry, each with fixtures and tests. Target ≥95% of financial SMS from the team's banks parsed correctly.
2. **Transaction resolution:** match to card (last 4) or account; merchant normalisation ("AMAZON PAY INDIA PVT" → Amazon); category and likely MCC (merchant table → categoriser → user correction); refunds/reversals net off.
3. **Cycles:** billing cycle and due date per card, learned from statement SMS/PDF, else from user input.
4. **Rewards and caps:** points/cashback per transaction under the rule version in force on that date (rules carry `effective_from`/`effective_to`); MCC exclusions; caps per period; reconcile with statement points when available.
5. **Milestones and fee waivers:** progress from actual eligible spend (milestone-excluded MCCs removed), pace forecast, "₹X more by DATE".
6. **Benefits:** entitlement per card (from catalogue) minus usage (from transactions and user check-ins) → "claim soon"; affinity score from spending → "you'd use most".
7. **Recurring detection:** subscriptions (same merchant, similar amount, ~7/30/90/365-day cadence) and autopays (mandate SMS).
8. **Recommendation:** as in PLAN.md, extended to debit cards, account UPI and net banking.
9. **Policy changes:** diff catalogue versions → affected cards → ₹/year impact from the last 90 days → alerts. Because rules are effective-dated, history stays correct and future suggestions change on the effective date.
10. **Insights ranking:** offers and tie-ups ranked by the user's spend at that merchant/category.
11. **Accuracy:** for every imported statement, predicted reward points for that cycle vs the statement's points, per card. Shown in card detail and in the debug report; this is the "published accuracy" PLAN.md promises.

## 7. Catalogue for the beta

Only the cards and banks the core team actually holds, but complete and verified: every earn rule, cap, exclusion, milestone, fee, benefit, and the current offers and tie-ups for them. **First task: collect the team's card list** (bank, card variant, network). Every fact has a source URL and `verified_at`. Policy changes are entered as new rule versions with effective dates.

## 8. Privacy and security

- Spending stays on the phone: payments, amounts, shops, SMS, statements and card digits are never sent. If the user signs in, our server gets their email and, if they allow it, usage counts (§1.4, `docs/privacy.md`).
- Database encrypted (SQLCipher via drift), key in Android Keystore; app lock with PIN/biometric; screenshots and screen sharing allowed by default during team testing (founder, 2026-12-11); Settings → Privacy → Allow screenshots off blocks them and the recent-apps preview. Block by default again before outside users.
- SMS: only financial senders read; raw text discarded after parsing.
- Accessibility helper: only active on the listed shopping apps, only reads the payment page amount and store, nothing stored.
- Clear consent screens for SMS, statements and the helper. Delete-all wipes the database, the error log and keys.
- Notifications are private: amounts are hidden on a secure lock screen.
- Backups: AES-256-GCM, passphrase of at least 8 characters (PBKDF2). Android cloud backup is off.
- SMS senders: only known bank sender IDs, catalogue template senders, or headers containing a bank name. Generic "BK/BANK/CARD" headers are ignored (any business can register them).

### 8.1 Threat model

| Threat | Control |
|---|---|
| Lost or borrowed unlocked phone | App lock (PIN/biometric, relock after 30 s, lockout after 5 tries, timed by the phone's uptime and not its clock); screenshots and recents blocked |
| Someone glancing at a locked phone | Private notifications; widgets hide amounts while a PIN or app lock is on |
| Stolen backup file | Encrypted, 8+ character passphrase, offline guessing slowed by PBKDF2 |
| Fake bank SMS | Sender filter above; phone-number senders ignored; amounts only from parsed templates; only a known bank sender, or one naming the card's own bank, can change dates, dues or points |
| Tampered catalogue (compromised `clutch-data` account or CDN) | Built (0.2.0): the card data is signed with an offline key; the app rejects unsigned, wrongly signed or older files and keeps the last good one; card data saved by 0.1.7 is dropped on upgrade; the signing tool is kept in the private repo |
| Malicious app sharing into Clutch | Only text and PDF shares are accepted; a shared PDF saves nothing until the user picks its card; no deep links into screens; notification taps open only known screens |
| Data leaving the phone | Only email and usage counts, with consent; there is no field an amount, shop or message could travel in (`app/lib/data/usage.dart`, tested); the debug report and unparsed-SMS report are redacted and shared only by the user |

## 9. Distribution

- Signed release APK (keystore kept offline, never committed).
- Published on GitHub Releases of a **public** repo (`clutch-releases` or `clutch-data`), because private-repo assets need login.
- In-app "update available" check against that release feed.
- **Play Store internal testing (to evaluate):** removes the Play Protect block, but Play policy restricts SMS permissions to approved use cases and Accessibility to apps that help users with disabilities. Check both policies before relying on it; the checkout helper may have to stay sideload-only.

## 10. Build order (real app)

1. **Week 1:** team card list → catalogue for those cards; contract v1 (transactions, accounts, subscriptions, autopays, benefits, insights); SMS fixture corpus from the team (redacted); UI: design system, onboarding, Home, Scan/Pay.
2. **Week 2:** SMS parsers + ingest + transaction resolution + cycles; UI: Spends, Transactions, Cards, Card detail.
3. **Week 3:** rewards/caps/milestones/benefits/recurring engines; payment confirmation via SMS match; UI: Insights, Alerts, Settings, widgets.
4. **Week 4:** statement PDF import; policy-change pipeline + effective-dated rules; Quick Settings tile + Share target; checkout helper (behind a flag); signed APK + update check; team install.
5. **Then:** fix what the team hits daily; Gmail import if statements via SMS/PDF prove too patchy.
