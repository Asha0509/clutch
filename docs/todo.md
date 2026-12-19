# Clutch: to-do list

The checklist of what is left to build, fix and test. **Why** each item exists is in `docs/tracker.md` (the P/C/M/R numbers);
**what** it should do is in `docs/SPEC.md`. Created 2026-12-08.

**Rule for every session:** tick, add or move items here in the same session as the work. "Done" = built, checks pass, pushed.
It counts as *proven* only after the phone test in section C.

Who: **CC** Claude Code · **AG** Antigravity (screens) · **You** founder · **T** testers. Size: S under 2 h · M about half a day · L a day or more.

## A. Build, in order

**One release at the end (founder, 2026-12-08).** Everything from here to "more value from cards" ships to testers as a single version, **0.2.0**. The numbers
0.1.8 to 0.1.12 below are only build steps: each is finished, checked and merged before the next, and none is released. Test builds go to the founder's
phone only. Payments and Plus stay out until people say they will pay (T2). The savings coach comes after.

### 0.1.8: the core promise works
- [x] Scanner keeps the shop's QR (P22) · CC
- [x] "Spent so far": engine, storage, interface (P11) · CC
- [x] "Spent so far" input (issue #21) · AG
- [x] "UPI app refused it? Try again" (issue #22) · AG
- [x] Spending simulation in the repo: `packages/clutch_engine/tool/simulate.dart` (P2) · CC
- [x] Unused cards (P14): measured, today's rule kept (`funding-readiness.md` B1c) · CC
- [x] "Closest to a reward" list (P13) · CC. Counting near targets for more in suggestions was measured and rejected
- [x] "Closest to a reward" on Home (issue #23) · AG
- [x] Instant discount named first in the reasons (P17) · CC
- [x] "Was this right?": storage and debug report (P10) · CC
- [x] "Was this right?" buttons (issue #24) · AG
- [x] Publish the 10 milestone values (P12), 12-11 · CC
- [x] Amex "4 payments of ₹1,500" milestone, ₹333, published and signed 12-11 (catalogue 2026.12.11-2) · CC

### Later, before about 25 outside users: know who uses it
**On hold (founder, 2026-12-08, later the same day).** The 2-5 friends test has no server, login or monitoring: they give feedback directly. Then Supabase, not PocketBase.
The app side is built and switched off (no `CLUTCH_SERVER` in the build); its server calls are written for PocketBase and need changing for Supabase.
- [x] Agree what is collected (P21, SPEC §1.4): founder said yes 2026-12-08 · **You**
- [x] Privacy policy and consent text drafted: `docs/privacy.md` (R4) · CC. **You** add a contact address; a lawyer checks it before public launch
- [x] Server chosen: Supabase, when we go to about 25 outside users (founder 12-08)
- [ ] Supabase tables and access rules, and the app's calls to it · CC · M
- [ ] A computer that stays on and a fixed https address for it · **You**, guided
- [x] Email login, log out, delete my account: app side, tested against a stand-in server · CC
- [ ] Login, consent and account screens (issue #27, on hold) · AG · M
- [x] Usage events: opens, time, screens, suggestions shown/followed, setup steps, "wrong suggestion", crashes. Saved offline, sent later; off switch · CC · M
- [ ] Admin: PocketBase's own dashboard with three reports (written, not yet run). Own page only if that isn't enough: testers, last active, active per day/week, where people stop, feature use, wrong suggestions, errors by version · CC · L
- [ ] Admin has its own strong login (PocketBase superuser; You set the password) · You · S
- [ ] New privacy wording in onboarding, settings, SPEC §8, install guide, pitch deck · CC, AG · S

### 0.1.10: easy setup
- [ ] Approve the setup flow (P24, SPEC §1.5) · **You**
- [x] Statement SMS of cards not added yet are kept, so billing and due days needn't be asked · CC (was a bug: they were lost)
- [x] "Set up automatically" flow (issue #30, without email) · AG
- [x] Setup fixes: wrong message after success, shared PDFs, people without a credit card (issue #32) · AG · M
- [x] Someone with only a bank account no longer gets the setup again on every open · CC
- [x] Import several statement PDFs at once: engine and storage (P23) · CC
- [x] Its screen (issue #28) · AG
- [ ] **After 0.2.0: Gmail (0.3.0)**, because small-payment SMS stop from 1 January 2027 (P26). Steps 0 to 8 in `gmail-plan.md` · CC, AG, You
- [ ] Gmail step 0: a Google account for Clutch and the Google project · **You**, guided
- [x] Gmail data side for 0.2.1 (connect, read bank mail on the phone, sender check, SMS/email counted once, disconnect). Screens: issue #38 · CC
- [ ] Gmail: add each tester's Gmail in Google Cloud → Audience → Test users; collect 3-5 redacted bank emails per bank to confirm the reader · **You**
- [x] Gmail step 5: find bank statements for 12 months, read on the phone, ask each PDF password once (P23; #48, 12-11; 12-19: account added from the statement) · CC · L, AG · M
- [ ] SMS formats for IDBI, IndusInd, Standard Chartered, SBI, HDFC, Axis (needs samples) · CC · M

### 0.1.11: bank updates feed
- [x] Signed card data: the app refuses anything not signed with the offline key (P10, SPEC §8.1) · CC
- [ ] **Back up the signing key** (`~/.clutch/catalogue.key` in Ubuntu) with the app keystore, offline · **You** · S
- [x] Load real recent bank changes (P3): 29 updates from June 2026 on, team's cards first · CC
- [x] Ignore noise in the daily crawl (P18) · CC. Replayed on 6 days: 57 flagged pages became 25. Watch the first scheduled run; PDFs still flag on any text change
- [x] Announcement pages are in the daily crawl (P18) · CC: ICICI ×2, HDFC, IndusInd, RBI ×2; SBI Card from India only. First scheduled run still to check. Details in `clutch-data-feed/drafts/sources.md` (local branch `feed-drafts`): ICICI notices (best), HDFC, IndusInd, RBI feeds, SBI Card (from India). NPCI, AU, YES, Federal refuse
- [x] Approval step: `pipeline/sign_catalogue.py` lists what would change on phones; nothing reaches 0.2.0 unsigned (P18) · CC
- [ ] Draft changes from the daily crawl automatically (P18) · CC · L. Until then: read the flagged pages by hand
- [ ] SBI Card and YES are outside the daily crawl (last read 12-01 and 12-03), AU web pages too: a regular run from India or by hand (P18) · CC, You · S. 12-11: SBI Card crawled from India, 18 sources unchanged; YES and AU pages still by hand
- [x] HDFC and ICICI terms of 12-08 read (P3): no reward rate, cap, annual fee or lounge rule changed. Drafts in `clutch-data-feed/drafts/changes-2026-12-08.json`, **not published**
- [x] Founder approved the 5 updates on local branch `feed-drafts` (4 ICICI, 1 Kotak 811), 12-08 · You
- [x] 12-09: 22 more drafted on `feed-drafts` (27 in all), from the banks' own documents, changes from June 2026 on and upcoming ones. Every number checked against the saved source text · CC
- [x] Founder approved the 27 (12-09); merged into `clutch-data` main with 2 more Atlas items · You, CC
- [x] Signed and published the catalogue 2026-12-09 (2026.12.09-3: 29 feed items, Atlas 2027 version, SBI fuel fee, Kotak 811 debit) · CC
- [x] Card rules: SBI Cashback and SimplyCLICK fuel fee, Atlas tolls out of milestones, Atlas fee ₹10,000 from 1 July 2027 (dated version). IndusInd fees left out: the bank's text doesn't say all or excess (GAPS.md) · CC
- [x] Axis 28 Aug 2026 (gift cards out of the fee waiver, in the feed) and Atlas 2027 (fee, miles) read and drafted · CC
- [ ] ICICI debit changes from 15 Dec 2026: the notice isn't linked on the notice board (the linked PDF is June's). Check again · CC · S (12-11: still June's; both notices now in the daily crawl list)
- [x] Feed record (`updates`) for changes the engine can't price (replacement fee, ended perk, no date given): today's `changes` entry needs a card field and a date (P18) · CC · M
- [x] Price a change to the minimum spend per cycle (`min_cycle_spend_inr` in `applyChange`, Kotak 811) · CC · S
- [x] General feed: every bank, newest first (P18) · CC
- [x] Feed screens: for you, latest, customise (issue #25) · AG
- [x] Personal feed: your cards first, ₹ effect, what to do, ranking that learns on the phone (P18) · CC
- [x] "Why you see this" and "what it does to your money" on every item, per year and month. Pricing for reward rates and fees exists (`priceChanges`); lounge and other perks are shown without ₹ · CC
- [x] Customise the feed: banks, cards, topics, hide, smallest ₹ for a notification · CC
- [x] Alert when a change affects your card: connected to the feed · CC

### 0.1.12: where my money goes
- [x] Each card by category, for any period (P19) · CC
- [x] Screens for this whole section (issue #26) · AG
- [x] EMI form loses paise, and two smaller fixes (issue #31, part 1) · AG · S
- [x] Fixed and variable spending, each payment counted once (P19) · CC
- [x] Work / personal / savings tags (P19) · CC
- [x] EMIs added by hand, with what is left and the extra cost (P20) · CC
- [ ] EMIs from SMS and statements (P20, needs samples) · CC · M

### 0.2.0: more value from cards
- [x] New-card suggestions from your own spending, net of fees, no commissions (P15) · CC
- [x] Its screen (issue #29) · AG
- [x] Keep, waive or close before the fee, from your own payments (P5) · CC. Also in Insights from 60 days before the fee
- [x] Renewal screen shows it (issue #31, part 2): today it is the same text for everyone · AG · M
- [x] "Clutch gained you ₹X": "Saved this month / year" on Home, only from confirmed payments (P4) · CC
- [x] "Use it before you lose it": alert 10 days before counted benefits (lounge, movies, golf) lapse, only for people who use them or spend that way · CC
- [ ] Points about to expire: needs expiry rules per card from the banks, not in the card data yet · CC · M, can wait
- [ ] Free and Plus split, payments, refunds (R1, R4). **Only after T2 shows people will pay** · CC, AG, You · L

### After 0.2.0: savings coach (SPEC §1.6, P25)
- [x] Subscription check: "Still using it?" · CC (screen in issue #26)
- [x] Each person's normal per category, and what is above it (#49, 12-11) · CC · M
- [x] What to cut, with ₹ a year, and a "2 of 3 months learned" progress line (#49, 12-11) · CC · M, AG · M
- [ ] True cost of each EMI (needs EMIs from 0.1.12) · CC · M, AG · S
- [ ] Test: tips judged useful by testers at least half the time; none for rent, health, education or insurance · T

### Launch steps (`gtm.md`)
- [x] Install guide, checklist and three daily questions for testers (`install.md`, `beta-test-plan.md` §2b) · CC
- [ ] 2-5 people we know with credit cards, 1-2 weeks, daily feedback · You
- [ ] Voice agent, for people who agreed to be called (§4b) · CC
- [ ] Early-access page: what you get, launch date, refund, terms, pay · CC · M, terms checked by a lawyer
- [ ] Payment account, tax and company question · **You** with a CA
- [ ] Verified login and a "lifetime member" mark on the account, before anyone pays · CC · M
- [ ] Early access in steps: 25, 100, then 500 · You

### Card data, alongside every release
- [x] Kotak 811 Debit Card (the founder's), 12-09 · CC
- [x] New cards found automatically: the daily crawl reads 16 banks' card lists and opens a `new-cards` issue on `clutch-data` · CC
- [ ] Each `new-cards` issue: check which links are cards, add them from the bank's page · CC
- [ ] Cards and debit cards testers hold but we lack (P6, P16) · CC
- [ ] HDFC offers (needs sign-in, so You), IDFC, YES, AU offers (P16) · CC, You
- [ ] Values the banks don't publish: ICICI Coral, IDBI, IndusInd Legend (`clutch-data` GAPS.md) · T can check their bank app
- [ ] YES Kiwi PDFs · CC · S
- [x] Compliance review 12-09 (data protection, Play policy, financial/ad claims): SMS kept for reporting now masks payee and shop names; delete-all also clears the Gmail trial; notification permission asked after setup, not at first start; privacy.md covers sent reports and the duties before any server; deck says "No bank logins". Wording for screens: issue #37 · CC
- [ ] Before Plus or public launch: host privacy.md with a contact address (needs the founder's choice of address), terms + refund terms, GST-inclusive price and one-tap cancel, a lawyer's read · CC + founder · M
- [~] Before the Play Store: ~~a `play` flavor without the checkout helper~~ (done 12-11, `make play-aab`); SMS, Data safety and Financial features forms (drafts in the 12-09 review notes, tracker §8) · CC · M

## B. Screens (Antigravity)

| Screen | New or change | Release |
|---|---|---|
| Spent so far: after adding a card, and in card detail | New step (issue #21) | 0.1.8 |
| "UPI app refused it?" on the Home "Did you pay?" card | Change (issue #22) | 0.1.8 |
| Closest to a reward, on Home and Cards | New section | 0.1.8 |
| "Was this right?" after a payment | Change | 0.1.8 |
| Email login and consent | New | 0.1.9 |
| Settings: account, what we collect, off switch, delete account | Change | 0.1.9 |
| Admin (web page, Claude Code builds it) | New | 0.1.9 |
| Setup: automatic or manual, progress, "we found 4 cards", what is missing | Redesign | 0.1.10 |
| Connect Gmail, statement passwords, several PDFs | New | 0.1.10 |
| Bank updates feed and filters; personal card in the feed | New | 0.1.11 |
| Bank change detail | Exists, check against the feed | 0.1.11 |
| Spends: per card, fixed and variable | Change | 0.1.12 |
| EMIs: list, add, detail | New | 0.1.12 |
| Suggested new cards, with comparison | New | 0.2.0 |
| "Clutch gained you ₹X" | New | 0.2.0 |
| Plus: what you get, pay, manage | New, after T2 | 0.2.0 |

Every screen also needs: empty, loading and error states, light and dark, large text.

## C. Tests

**Every change (automatic):** format, analysis, all tests; hand-checked ₹ tests for money; upgrade test when the database changes; backup and restore include new data.

**Card choice**
- [ ] Simulation before and after each change: average, worst case, how often it loses to a simple card-per-shop note (P2)
- [x] 20 real situations worked out by hand and checked with every change (`situations.md`) · CC
- [ ] Read `situations.md` and say if an answer looks wrong, and decide the one disagreement · **You** · S

**Without a credit card** (the founder has none, so the team's phones are the first real card test)
- [x] Automatic: every screen opens on the real engine and card data, for someone with five cards and someone with only a bank account (`app/test/every_screen_test.dart`)
- [ ] Clutch Demo on the founder's phone: sample cards, sits beside the real app (`make demo-apk`) · You
- [ ] Real app on the founder's phone with a bank account and debit card: scan and pay, bank SMS, spends · You

**Real phone** (0.1.8 onwards; results in `docs/upi-handoff.md` and `docs/beta-test-plan.md`)
- [ ] Scan and pay on GPay, PhonePe, Paytm: shop sticker, billing machine, person · You
- [ ] Bank SMS confirms the payment, also when Clutch is closed · T
- [ ] Update from 0.1.7 keeps all data (passes in the automatic test) · You
- [ ] Alerts and widget overnight on each phone brand · T
- [ ] Points estimate against real statements, two or more in a row (P1, P9) · T

**Server and login (0.1.9)**
- [x] Automatic test that no amount, shop, SMS text or card digits can be in anything sent
- [ ] One tester can't read another's data; the admin is closed to everyone else
- [ ] Offline use works; delete account removes the server data (passes on the stand-in server, repeat on PocketBase)

**Setup (0.1.10):** [ ] a new person finishes in under 5 minutes without help · [ ] every "no" to a permission still leads to a working app · [ ] importing the same payments from SMS, PDF and Gmail counts them once

**Feed (0.1.11):** [x] every update has a bank source and was approved · [x] unsigned or altered card data is refused · [ ] ₹ effect checked by hand for 5 changes

**Analytics (0.1.12):** [x] fixed + variable = total · [x] cards add up to the overall total (was wrong after a refund, fixed) · [x] refunds and EMIs aren't counted twice

**Security**
- [x] Focused review of the app before 0.2.0 (source only): nothing serious, 5 small fixes (`tracker.md`, 2026-12-08) · CC
- [x] Audit of the app and card data with the security-audit skill, quick profile (partial, source only): 7 leads, 6 fixed, lock is the other (`tracker.md`, 2026-12-08) · CC
- [x] App lock can't be skipped by moving the phone's clock back (issue #33) · AG
- [x] Coming back after 30 s keeps what was typed or open (issue #34) · AG
- [x] A fake SMS can't confirm a payment any more. One from a lookalike name can still add a line to the list, marked "check the details" · CC
- [ ] On a phone: open a password-protected PDF (its encryption library was updated); the checkout bubble disappears on leaving the shop and on locking
- [x] Crawl with a read-only token; `pipeline/extract.py` refuses a changed id or source link · CC
- [ ] The same for login, server and admin, when Supabase is added
- [x] Audit run-2 before 0.2.0 (12-09): 4 leads, 3 fixed, relock in issue #35 · CC
- [x] Issue #35 relock timer, merged 12-09 · AG
- [x] Run-2's three uncovered areas checked by hand 12-09 (links https only from signed data, seed is the last signed file, drafter output reviewed and number-checked): nothing to fix. Repeat in the full audit before launch · CC
- [ ] Full audit with the same skill before public launch, then fix and run again
- [x] 6-digit PIN (4 to 6 digits already worked); widget hides amounts when a PIN or app lock is on (P10)

**Do people want it?** [ ] T1 team beta · [ ] T2 five strangers · [ ] T3 thirty strangers · [ ] T4 same cards in rival apps (`tracker.md` §4)

## D. Needed from you
- [ ] Say yes or change: the setup flow (SPEC §1.5)
- [ ] Phone test of scan and pay on the test build 0.2.0-test5 (don't wait for the end)
- [ ] From testers: EMI messages, unread bank SMS (Settings report), which debit cards they hold. Names and numbers removed
- [ ] Accounts I can't create for you: server (0.1.9), Google project (0.1.10), Play Store ($25, later)
- [ ] NSRCEL form

## E. Not now, on purpose
Full card numbers · moving money · bank logins · iPhone app · commissions on cards · dues through Bharat Connect and Account Aggregator
(need a company or licence) · prices of single products (stores don't share them) · voice agent (after decks and beta, `tracker.md` §4b)

## 0.2.1 fixes from team testing (2026-12-09), published 2026-12-09

- [x] SMS never imported for testers on a fresh 0.2.0: sync waited for a 180-day import that had to finish in one go (slow on busy phones, stopped when the screen was left, never ran if SMS was allowed later). Sync now runs/resumes it; import skips non-bank senders, writes in batches, saves progress per batch.
- [x] SBI UPI "debited by 250.0 … trf to" read; payee stops at "Refno".
- [x] Negative spends: refund only when the money arrives (not "initiated / will be credited"); a statement credit counts as a refund only if it says refund/reversal/cashback; total never below ₹0 (`spentPaise` added; screen #43). Schema v12 removes statement bill payments saved as refunds.
- [x] Card bill paid from a bank account = transfer, not spending: payee looks like a card bill, or the card shows the same amount within 3 days (SMS, email or PDF, either order).
- [x] Removing a card or account removes its payments, statements, autopays, Pay taps and check-ins.
- [x] Statement failures go to the debug report (Android error class; which parts were missing), never text or amounts.
- [~] Statement layouts: Kotak account (12-09) and Kotak League card (12-10, from photos) done; account statements supported since 0.2.2. Still need one redacted statement per other bank.

## 0.2.2 (published 2026-12-10)

- [x] Account statements (withdrawal/deposit/balance) import into the account by its last 4; else "which account?" · CC
- [x] PIN length stored, so the lock shows the right number of dots (screen: issue #44) · CC
- [x] Import feedback: progress, "found N payments", PDF errors with a reason (screen: issue #45) · CC
- [x] **Ask, don't decide** (founder 12-09, Fold-style tagging): bill matched only by amount, card credit without refund or payment words, money in from a shop, statement row with unclear direction, unknown payee (spending / family / own account / category), refund with several possible purchases. Counted the most likely way and marked "Needs a check" until answered; answers about a payee apply to its past and future payments; refunds link to their purchase and count in its month. Schema v13 · CC
- [x] "Check these payments" card, badge, refund link (issue #46), merged 12-10 · AG
- [x] PIN dots (#44) and import feedback (#45) screens, merged 12-10 · AG
- [x] Release 0.2.2 · CC

## From the fintech watchlist (founder approved 2026-12-10, `tracker.md` "Indian fintech watchlist")

1. [x] **Card limit alert** (from Oolka) · CC · M. Data side done 12-10; field and label: issue #47 (AG). Read "Avl Lmt" from card SMS (not bank balances), credit limit from statements or typed in, alert when 30%+ of the limit is used. Shown as a "Caps" alert until the UI adds its own label. Input field: ui issue.
2. [~] **Catalogue: new-card suggestions** (Scapia, Kiwi, POP Yes Bank card, FD-backed cards) · CC · M. Only from the issuers' own pages, with source URLs. Kiwi (`yes-kiwi`) and Kotak 811 (FD-backed) already in. Scapia: federal.bank.in and scapia.cards block automated reading (12-10), so read in the founder's Chrome + `import_manual.py`. POP card: yes.bank.in is manual too, and POPcoin value varies by redemption (skip rule unless the bank states a ₹ value). **12-10:** Scapia Visa + RuPay added (`federal-scapia`, `federal-scapia-rupay`) from the Federal cardholder agreement on Scapia's file host; federal.bank.in shows a CAPTCHA even in Chrome. Signing waits on the founder's approve code. POP card skipped: Yes Bank PDFs only open in Chrome's viewer and POPcoins have no bank-stated ₹ value. More FD-backed cards: next.
3. [ ] **UPI app cashback in Scan & pay** (from POP, super.money) · CC + AG · L. Needs a catalogue shape for UPI-app offers and verified offers first.
4. [ ] **UPI EMI detection** (from Kiwi) into EMI tracking · CC · M. Needs real SMS samples of an EMI on UPI.

- [x] **0.2.3 published 2026-12-11:** card limit alert + field (#47), Kotak card statements, Scapia, 10 milestone values (catalogue 2026.12.11-1, signed) · CC

## Towards 0.3.0 (founder approved 2026-12-11; plan: background reading first)

1. [x] Background reading: Gmail in WorkManager jobs (silent pass from `clutch_sms_inbox`), `SmsArrived` receiver reads new bank SMS while closed, 30-min mail job while Gmail is connected (12-11) · CC
2. [x] Matching across SMS, email and PDF: test passes, no fix needed (12-11) · CC
3. [x] Statements from Gmail attachments (#48 merged 12-11) · CC, AG
4. [x] "Small payments may be missing" notice (#48 merged 12-11) · CC, AG
5. [x] Savings coach, rules first (#49 merged 12-11) · CC, AG
6. [x] Daily `bank-changes` issue with changed lines (₹, %, dates) per page and the cards citing it (`clutch-data/crawler/digest.py`) · CC
7. [x] `play` flavor without the checkout helper, `make play-aab` · CC
8. Not now (founder): security/privacy work during team testing. [x] "Allow screenshots" on by default
9. [~] Points expiry: `points_expiry` in schema + 8 cards from banks' MITCs; no expiry alert (Clutch doesn't know when each point was earned); others in GAPS.md · CC
10. [x] UPI-app cashback and POP: checked, nothing with a stated value (super.money "up to 5%", POP site down); in GAPS.md · CC
11. [~] Google verification: package ready (`docs/google-verification.md`, `docs/site/`); you publish the pages, record the video, submit · You

## Payment reading, simplified (founder approved 2026-12-19)

1. [x] Statements import without "add the account first": account added from the statement (IFSC → bank) · CC
2. [x] Email fixes from 12 real Kotak email kinds, kept as tests in `kotak.txt` · CC
3. [x] ₹1/₹2 holds paired with their reversals; "CHRG:" rows = bank charges; UPICRADJ = money back · CC
4. [x] Card statement identity check: not needed (credits are refunds only when they say so) · CC
5. [ ] Re-test on the emulator with the founder's Gmail: 12 months of statements import · CC + You
6. [x] AI models parked (`tracker.md` decision 12-19) · CC

