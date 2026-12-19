# Clutch: strategy tracker (start here)

One place for **decisions, gaps, tests and research**. Details live in the linked files; this file says where things stand.
Last updated: 2026-12-09.

**Rule for every session:** whenever something is decided, researched, tested or disproved, update this file in the same session.
Never delete an old decision or a wrong claim: mark it replaced and say why. Technical state stays in `docs/session.md`.

**What to build next, as a checklist: `docs/todo.md`.**

## 1. Where we are

- **Stage:** 0.2.0 published 2026-12-09 (GitHub Releases); friends test next. Second stress test: `funding-readiness.md` Part C (odds still ~4%: paying and staying didn't move).
- **Biggest unknown:** will strangers pay, and have a reason to *keep* paying?
- **Odds on today's plan:** ~4% of becoming a small paying business (our judgement, `funding-readiness.md` B2).
- **Now:** team and friends install 0.1.7 and import statements.
- **Next decision point:** what the team and friends report on 0.1.7.

## 2. The plan to raise the odds

The four steps multiply: works 80% x gains 60% x pays 25% x stays 35% = ~4%. **Paying and staying are the weak links.**
If both doubled, the total would be ~17%. Perfecting "works" alone would only move it to ~5%.

So the order is **customer proof -> product change -> marketing -> revenue model**, not all at once:

| Order | Work | Why here | Done when |
|---|---|---|---|
| 1 | **Customer proof:** who has this problem again and again, and what would they pay for? | Every other choice depends on it | T2 and T3 pass |
| 2 | **Product change:** fewer features, one promise: "set your cards up right, then get told when something changes" | Attacks "stays", the reason people would cancel | Strangers name a recurring reason to pay |
| 3 | **Marketing:** one channel (TechnoFino/Reddit), one type of post (a bank change priced in rupees) | Recruiting T2 is already marketing. Scaling before people stay wastes it | People come without being asked personally |
| 4 | **Revenue model:** keep the test prices; choose between plans from what people actually buy | Can't be chosen by thinking | T3 shows which option sells |

## 3. All gaps

Status: open / doing / waiting (on someone) / done / dropped.

### Customer (most important)
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| C1 | No stranger has used Clutch | Recruit 5 people with 3+ cards, no friends or family | Founder | open |
| C2 | No proven reason to keep paying after the cards are set up | Ask in T2: "what would you pay for next month?" | Founder | open |
| C3 | Target customer is vague ("3+ cards") | Narrow it after T2: who gained most and cared most? | Both | open |
| C4 | Rivals' apps never tried, only their pages read | Run the same cards through Zenidhi and SaveSage (T4) | Founder | open |

### Product
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| P1 | Accuracy has no real figure | 0.1.7 is out; team imports 2-3 statements in a row per points card | Team | waiting |
| P2 | Engine can lose to a simple card-per-shop note: 33 of 120 simulated cases, worst -₹1,979 a year (but better on average) | Four simple fixes tried 12-07, none good enough, engine unchanged (`funding-readiness.md` B1b). Next idea: compare whole-period outcomes | Claude Code | open, not blocking 0.1.7 |
| P3 | 0 bank changes loaded, though this may be the main reason to stay | Load recent ones for T2's cards first | Claude Code | done (29 updates, 12-09) |
| P4 | No gains report | By hand for T2, then build the screen if T2 passes | Claude Code, Antigravity | open |
| P5 | Doesn't say which cards to keep, drop or get, net of fees, in one place | Include in the hand-made reports | Claude Code | open |
| P6 | Thin coverage: 8 HDFC, 6 Axis, 4 SBI Card, 3 ICICI of 69 | 70 cards (Kotak 811 Debit added 12-09). **New 12-09:** the daily crawl reads 16 banks' card lists and opens a GitHub issue when a new link appears (`clutch-data/crawler/discover.py`). Adding a card stays by hand from the bank's own page | Claude Code | doing |
| P7 | Statement import ignores points per transaction | Ask testers if their statement shows them | Team | waiting |
| P8 | 57 merchants, none with a merchant code | Only if the shop map goes ahead | Claude Code | open |
| P9 | PDF points reading tested only on made-up text | Real statements on testers' own phones | Team | waiting |
| P11 | Milestone progress starts at zero without SMS or statements | "Spent so far" per card and period: engine, data and contract done 12-08. Input screen: `ui` issue | Antigravity | in progress |
| P12 | 24 of 37 milestones have no rupee value, so they don't affect suggestions | 10 sourced (Amex ×2, SBI Elite ×4, Diners, YES Essence, AU Altura Plus, Axis My Zone), 14 can't be (`clutch-data` GAPS.md). On branch `milestone-values`, **not published**: the simulation says they help or are about neutral (B1c); go out after 0.2.0. **Published 2026-12-11** | Claude Code | done |
| P14 | With ₹0 tracked, the engine assumes a 50% chance of every milestone and fee waiver, so an unused card can win | Alternatives measured on 240 simulated people, none better overall (`funding-readiness.md` B1c). Today's rule stays; check again with testers' real spending | Claude Code | closed for now |
| P13 | People can't see which card is closest to a reward | List built (`closestRewards()`), screen is issue #23. Giving near targets extra weight in suggestions earned less in the simulation, so not done | Antigravity | screen open |
| P15 | No suggestion of cards the user doesn't own: `AdviceKind.betterCard` exists but nothing produces it | Built (`new_cards.dart`, Insights screen #29): replays the last 90+ days on every catalogue card, net of fees with GST | Claude Code | done |
| P16 | Discounts are per shop, not per product, and only 28 offers are loaded (none HDFC). Only 3 debit cards have rules | More offers and debit cards for the cards testers hold | Claude Code | open |
| P17 | Reasons are sorted by rupees, so an instant discount isn't always named first (SPEC §1.1) | Built: an instant discount is moved to the first reason (`_reasons` in `recommend.dart`) | Claude Code | done |
| P18 | Bank-updates feed (SPEC §1.2): pricing a change for the user is built, but 0 changes are loaded (P3), and there is no general feed or personal ranking | Load real changes first, then the general feed, then ranking on the phone | Claude Code, Antigravity | open **12-11:** daily `bank-changes` issue lists changed ₹/%/date lines per page (`digest.py`). |
| P19 | Spending analytics (SPEC §1.3): no category split per card, no fixed/variable split, no work/personal tag | Built: category split per card, fixed and variable, work/personal tags (`spending.dart`, Spends screen #25) | Claude Code, Antigravity | done |
| P20 | EMIs aren't tracked at all | Manual entry and list built (`saveEmi`). From SMS and statements still needs testers' samples | Claude Code, team | doing |
| P21 | No sign-in, usage analytics or admin, so beta use can't be measured unless testers share their stats by hand | SPEC §1.4: email login for the beta, usage events only, admin page. What is collected: approved 12-08. On hold: no server for the 2-5 friends test; Supabase before about 25 outside users (founder 12-08). App side built, switched off | Claude Code, Antigravity | open |
| P22 | Scan to UPI app has never been tested on a real phone | Fixed on main 12-08: the shop's QR is kept (order reference, signature, own name and code), and "open without amount" exists for refusals (its button is a `ui` issue). Ships in 0.1.8; then fill the table in `docs/upi-handoff.md` | Antigravity, founder's phone | waiting for UI and test |
| P24 | First setup is too much work | SPEC §1.5 (proposed): one "Set up automatically" button, SMS and Gmail each with its own consent, cards found by Clutch, manual as fallback | Founder to approve | needs decision |
| P23 | Card history without SMS needs many PDFs, picked one at a time | Gmail import of past statements, read on the phone (SPEC §2: up to 100 named test users, consent renewed every 7 days). Later, with a company: dues through Bharat Connect | Claude Code | proposed |
| P25 | No advice on what to cut, which subscriptions to stop or whether an EMI is worth it | SPEC §1.6: savings coach that unlocks on evidence, not days. Needs P19 and P20 | Claude Code, Antigravity | doing: rules engine + data built 12-11 (`coach.dart`), screen issue #49 |
| P26 | **Bank SMS for payments of ₹500 and below become optional from 1 January 2027**; email alerts are compulsory for every amount if the bank has the address (RBI/2026-27/167, read on rbi.org.in). ICICI stops small SMS on 7 January (bank notice, read), HDFC for UPI on 1 January (news). Small payments will be missing: spends, milestones and caps count too low | **Decided 12-08: Gmail is the next big feature after 0.2.0.** Plan, limits and steps: `gmail-plan.md`. Until then statement PDFs fill the gap | Claude Code, Antigravity, founder (Google project) | planned **12-11:** Gmail read in the background (30-min job, SMS receiver), statements from Gmail, "small payments may be missing" notice (#48). |
| P10 | Security: unsigned catalogue, widget amounts visible, 4-digit PIN, no "wrong suggestion" button | Done: signed card data, widget hides amounts under app lock, 4-6 digit PIN, "Was this right?". Left: nothing before strangers | Claude Code, Antigravity | done |

### Marketing and distribution
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| M1 | Hard to install (Play Protect) | Play testing track after the team beta. Cost: $25 once, so it doesn't need funding. New personal accounts need 12 testers for 14 days running before public release; organisation accounts don't | Founder | waiting |
| M2 | Nobody knows Clutch exists | One useful post on a real bank change (needs P3) | Founder, Claude Code drafts | open |
| M3 | No landing page or waiting list | One page, only once the promise is settled | Claude Code | open |
| M4 | No iPhone app | After the pilot | - | dropped for now |

### Revenue and business
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| R1 | Nobody has paid | T2, then T3 | Founder | open |
| R2 | ₹79/month may sell one month and lose the user | Test a one-time "card setup report" beside the plans | Both | open |
| R3 | Too small even if it works (~₹16 lakh kept in year 3, base case) | Find a second income: business owners or licensing. Interview, don't build | Founder | open |
| R4 | No way to take money, refund terms or privacy policy | Before T2 asks for money; CA and lawyer | Founder | open |
| R5 | No moat today | Shop map idea needs P7 and opt-in sharing | Both | open |

### Funding
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| F1 | Founder story | Done 12-07: heard shoppers in a mall queue wish for this, asked them and a few others, refined it. Solo founder, final-year B.Tech, BVRIT Hyderabad. Testers are friends, so say "friends", not "team" | Founder | done |
| F2 | Pitch deck | Complete 12-07 (`docs/pitch/`): 7 slides to NSRCEL's guideline, then 6 appendix slides (market proof, TAM/SAM/SOM, user flow, revenue projection, go-to-market, competitors). Weak spots: no outside users, small year-3 sales, solo | Founder submits | done |
| F3 | Which funds to apply to | Founder has the list; Claude Code doesn't research this | Founder | doing |

## 4. Tests

| ID | Test | Pass mark | Result |
|---|---|---|---|
| T0 | Simulation: does Clutch beat other ways of paying? | Beats the simple note | **Failed on that** (about ₹0 at ₹50,000 a month); **passed** against one ordinary card (+₹6,895). 2026-12-07 |
| T1 | Team beta, 2 weeks | `beta-test-plan.md` §5 | Running |
| T2 | Five strangers, hand-made reports, ask for money | 3 of 5 gain ₹1,800+, 1 pays | Not started |
| T3 | Thirty strangers, three plans | Typical gain ₹1,800+, 6 of 30 pay | Not started |
| T4 | Same cards through Zenidhi and SaveSage | We name one thing we do clearly better | Not started |

**If T2 fails:** change the promise or the customer once and repeat it. If it fails again, stop building and decide whether to continue.

## 4b. Voice survey: what must be settled first

- **Who to call.** There is no lawful ready-made list of people with several cards. Never buy one. Call only people who asked to be
  called: a short form ("3+ cards? Can we call you for 3 minutes?") shared by friends, TechnoFino and Reddit. Friends' friends opt in themselves.
- **Rules.** TRAI now defines calls started by software, including artificial voices, as application-to-person calls, and promotional calls
  must come from a registered 140-series number. An invitation to a beta or waitlist may count as promotional. Whether an opted-in
  survey call needs registration isn't settled by what we read: ask the calling provider and a lawyer before the first call.
- **On the call:** say at once that it's an AI, who is calling and that it's recorded; let people stop at any time. Never ask for card
  numbers, last 4 digits, OTPs, bank logins, income or exact dues: it would look like fraud, and we don't need it.
- **What answers mean.** "I'd pay" on a call is interest, not proof. Ask what they did last time, not what they would do. Proof is T2/T3.
- **First 10 calls by a person,** to find the right questions. Then the agent.

## 4c. Launch plan and paid early access

Moved to `docs/gtm.md` (steps, gates, rules for taking money).

## 5. Decisions

| Date | Decision | By | Status |
|---|---|---|---|
| 12-07 | Publish the Full app only; Lite stays in the code | Founder | Active |
| 12-07 | Thorough team beta before the Play Store | Founder | Active |
| 12-07 | 0.1.7 waits for the accuracy screen | Founder | Done: 0.1.7 released 12-07 |
| 12-07 | Opt-in anonymous sharing with rewards is the moat direction | Founder | Active, long term |
| 12-07 | No card commissions | Founder | Active. Not promised publicly as "never" until T3 |
| 12-07 | ₹999 a year | Proposed | Replaced: founder judged it too high |
| 12-07 | Monthly, quarterly and yearly plans | Founder | Active. Prices ₹79 / ₹199 / ₹599 are ours to test |
| 12-07 | Paytm-style payments model | Founder's idea | Advised against (licence, thin margin); founder hasn't confirmed |
| 12-07 | **Order: (1) make the app good enough and release it, (2) team and friends test it, (3) decks and forms for idea-stage / pre-seed money, (4) voice agent for survey and waitlist** | Founder | Active. Replaces our proposed "T2 before more building" |
| 12-07 | Voice agent in Telugu, Hindi and English calls people with several cards, asks about need and price, offers beta or waitlist, fills a response sheet | Founder | Planned, after the release and the funding material. See section 4b |
| 12-08 | **Launch plan:** (1) 2-5 people we know who have credit cards test for 1-2 weeks, with daily feedback; (2) then the voice agent; (3) up to 500 paid early-access members at ₹80-100; (4) that money pays for the store launch | Founder | Active. Details and open points: `docs/gtm.md` |
| 12-08 | Early-access members get **lifetime access**, no subscription ever | Founder | Active. What "lifetime" covers is to be written down first |
| 12-08 | Prices stay **Free, ₹79 a month, ₹199 a quarter, ₹599 a year** for now (₹499 a year was considered). Deck and form already match | Founder | Active; still to be tested with real money |
| 12-19 | **Reading payments: plain checked rules, no AI model.** Statements by arithmetic (each row proved by the running balance), emails/SMS by wording rules with real fixtures, ask the user only about payees that repeat. The AI models (TF-IDF, MiniLM, small LLMs, Kaggle teacher) are parked; bench scripts stay in `pipeline/bench` | Founder | Active. Revisit only if rules fail on real mail from several banks |
| 12-08 | **One release at the end (0.2.0)** instead of 0.1.8 to 0.1.12 one by one | Founder | Active. Build steps stay; test builds go to the founder's phone only |
| earlier | Team and friends' card list given; the catalogue was built from it | Founder | Done. **Don't ask for it again** |
| 12-07 | New promise: "set up right, then told when something changes" | Proposed | **Waiting for founder** |
| 12-07 | Order in section 2, and T2 before more building | Proposed | Replaced by the founder's order above. T2 stays as a test, fed by friends-of-friends and the voice survey |

## 6. Claims we got wrong (don't repeat them)

- "Only app that advises before you pay": SaveSage, Zenidhi and CCReward do too.
- "Only app that checks against statements": Zenidhi does.
- "No commissions makes us unique": Zenidhi promises it too.
- "5% of users will pay": the regional median is 0.7-1.4% of installs.
- "Planning the whole year is a stronger reason to pay": the simulation gave ₹0 extra in four of six card sets.

## 7. Where the research is

| Topic | File |
|---|---|
| Play Store policy, rivals, business model, moat, marketing ideas | `docs/strategy.md` |
| Prices, TAM/SAM/SOM, proof of concept, pilot stages | `docs/business-case.md` |
| Funding gaps, simulation, failure odds, kill risks | `docs/funding-readiness.md` |
| Launch plan (go-to-market), paid early access | `docs/gtm.md` |
| What the team tests | `docs/beta-test-plan.md` |
| Technical gaps and catalogue to-dos | `docs/gaps-and-next-steps.md`, `clutch-data/catalogue/GAPS.md` |
| Technical state, how to build and release | `docs/session.md` |

## 8. Log

- **2026-12-07:** v0.1.6 released. Researched Play policy, rivals, business model, moat, market size. Set test prices. Built accuracy
  (engine and data). Ran the simulation and stress test. Created this tracker.
- **2026-12-07 (later):** founder set the order: app, testing, funding material, voice agent. Reviewed the accuracy screen; started the engine fix (P2).
- **2026-12-07 (evening):** 0.1.7 released. Four engine fixes tested and rejected.
- **2026-12-07 (night):** NSRCEL Women Startup Program (Kotak BizLabs): form answers drafted, deck built. Use "base case", not "cautious", for the SOM: 1.9% paying is where the region's top quarter starts.
- **2026-12-07 (late):** Deck numbers reworked. Simulation gain (₹2,045) tried as a headline and removed: B4 says not to quote it, and a simple note does as well for a typical card set. Five-year projection added to `business-case.md` §2. Zenidhi now lists 186 cards.
- **2026-12-07 (final deck pass):** Biggest remaining deck risk: the MVP link asks reviewers to pause Play Protect. Proposed, not decided: publish the Lite APK (no SMS or Accessibility) for reviewers, and a 60-90 s demo video.
- **2026-12-08:** Founder asked about taking the full card number to fetch data and drop SMS. Finding: the number alone fetches no transactions, and storing it adds legal, security and trust risk (RBI lets non-issuers in the payment chain keep only last 4 + issuer name: https://www.rbi.org.in/Scripts/BS_ViewMasDirections.aspx?id=12159). The SMS-at-scale worry is valid. Proposed, not decided: make statements the base, add bank emails through Gmail, keep SMS optional.
- **2026-12-08:** Founder's direction: suggest by usage so each card reaches its milestones and fee waivers. Checked on the real engine: Amex ₹100 from its ₹4,500 waiver beats a higher-cashback card on a ₹500 payment. Order agreed: "Spent so far" first; P12 and P13 proposed next.
- **2026-12-08:** Milestone values researched. Near-target cases work on the real catalogue (Amex ₹500 short: ₹345 on a ₹600 payment; SBI Elite ₹1,000 short: ₹2,522 on ₹1,500). Held back because of P14.
- **2026-12-08:** Founder restated the core proposition; now SPEC §1.1. Already in the engine: steps 1, 2 and 4, and step 3 except "closest to a milestone" (P13, P14). Missing: new-card suggestions (P15).
- **2026-12-08:** Founder added the personal bank-updates feed and fuller spending analytics (SPEC §1.2, §1.3). Proposed split: feed free, personal ₹ effect in Plus; fits strategy §4.4. Founder's reference for analytics: Budget Karo (a free Indian budgeting web app; its EMI and fixed/variable features not confirmed).
- **2026-12-08:** Founder asked for sign-in, user analytics and an admin. This reverses "no account, no server" (SPEC §8, onboarding, deck). Proposed: usage goes to a server, spending never does.
- **2026-12-08:** How other apps show dues: Bharat Connect's credit card category takes the registered mobile number + last 4 digits and returns total billed, minimum due and due date, not transactions (circular NPCI/2022-23/BBPS/007, https://www.bharat-connect.com/strapi/uploads/007_Bharat_Bill_Payment_System_Introduction_of_Retail_Credit_Card_Category_05_12_2022_fa3f817284.pdf). Paytm's pages ask for the card number and fetch the same three things. No evidence found that Account Aggregator carries credit card data. So the full card number still isn't needed.
- **2026-12-08:** Founder prefers a simple email login for the beta instead of Google sign-in (P21). What is sent is still to be confirmed.
- **2026-12-08:** `docs/todo.md` created: features by release, screens, tests, what the founder must do. Noted conflict: section 2 says "fewer features, one promise", while the new list is long. Resolved for now by small releases, core promise first; Plus only after T2.
- **2026-12-08:** Founder added a savings coach that learns behaviour and unlocks later (P25), and is happy with the privacy approach.
- **2026-12-08:** Seven changes to the card choice measured, none adopted. #21 and #22 merged; #23 and #24 sent to Antigravity.
- **2026-12-08:** Founder asked how bank updates stay current. Proposed: automatic daily check of official pages, draft by AI, a person approves, then the published
  `catalogue.json` (phones fetch it every 6 h). No own API server needed. The crawl works (135 pages a day, 0 failures) but nobody reviews its output yet: 0 bank changes published.
- **2026-12-08:** Server options for P21. Founder wants completely free and open source, not a company's free plan. Finding: the software can be free, the always-on computer and
  fixed address can't fully be (Cloudflare quick links are for testing and change address; Tailscale's free plan is non-commercial). Candidate: PocketBase (MIT, one file), but its
  own docs say "NOT recommended for production critical applications yet" and the GitHub repo was archived and moved on 2026-10-26. Alternatives: Supabase (Apache-2.0) or
  Appwrite (BSD-3) on our own machine, heavier. **Not decided.** Proposed: no server for the 2-5 home testers, choose before paid early access.
- **2026-12-08:** **Server decided (founder): PocketBase for the first 2-25 people, Supabase before 100.** This replaces "no server for the home testers". Login design: the email is
  only a label and each phone has its own random key, because an unverified email must not open anything. Only fixed names and counts can be sent.
- **2026-12-08:** Built for 0.2.0: bank updates feed, fixed/variable spending, tags, EMIs, "Still using it?", login and usage, several PDFs at once, new-card suggestions. Screens: issues #25 to #29.
  New-card suggestions are deliberately low: offers, milestones and joining gifts aren't counted, and fees include 18% GST.
- **2026-12-08:** SBI Card notices read: nothing that changes our four SBI cards.
- **2026-12-08 (later):** **Founder changed the server decision: none for the 2-5 friends test**, they give feedback directly. Supabase when we move outside the circle to about 25 people who pay. PocketBase is dropped.
- **2026-12-08:** **Security review of the app (focused, source only, not a full audit).** Nothing serious. Fixed: another app could open any Clutch screen (behind the lock);
  the wait after wrong PINs dropped to zero after about 60 tries; a statement whose password was never typed, and scanned photos, stayed in the app's private cache;
  shared files had no size limit; delete-all left the checkout helper's card hints. Known and left: moving the phone's clock forward skips the PIN wait; SMS senders are
  matched by bank name, so a registered sender with such a name could plant a payment.
- **2026-12-08 (evening):** **Security audit (quick profile, source only, partial).** 0 confirmed, 7 leads, each re-checked by a second reviewer. Fixed: a QR could carry a hidden second amount into the
  UPI app; a lookalike sender could change a card's dates and points; another app could leave a PDF that got imported; the checkout bubble could stay after leaving the shop; card data saved
  unsigned by 0.1.7 stayed trusted; the signing tool ran from the public repo. The seventh, moving the clock back to skip the relock, is fixed in issue #33; its side effect (lost input) in issue #34. Also fixed: restoring a backup could switch the lock off, refunds could
  confirm a payment, an SMS between scan and Pay dropped the shop's order number, Bouncy Castle 1.72 → 1.87 (10 published vulnerabilities). 174 package versions checked against OSV; no others affected.
  Second round, fixed: the PIN wait uses time since the phone started, not its clock; only a known bank, or the bank of that card, can confirm a payment; deleting everything stops an SMS read
  still running; backups are 3 times slower to guess (old ones still open). Known and left: a lookalike sender can still add a payment to the list, where it can be deleted. Reports: `~/security-audit-skill/clutch/run-1/` (not in the repo).
- **2026-12-09:** **Funding options researched** (`docs/funding-options.md`): apply now to the college E-cell, NSRCEL Campus Founders/Launchpad, KSUM Idea Grant; Campus Fund with test data; SISFS needs a company and DPIIT first.
- **2026-12-09:** **Feed filled (drafts):** 27 bank updates ready for approval on `clutch-data` branch `feed-drafts`. The crawl's 46 flagged pages held almost no rule changes (counters, phone numbers, articles); the real source was the banks' own rule PDFs and notice pages already saved, which list every change with its start date.
- **2026-12-09:** **Second stress test (0.2.0)**, `funding-readiness.md` Part C. All SPEC app features built; feed empty, nothing tested on a real phone, no stranger yet. New worst risks: no real users, small-payment SMS stop 1 Jan, empty feed, no single promise. Idea to test: read bank notifications on the phone as a second source besides Gmail.
- **2026-12-09:** **Security audit run-2** (quick, scoped to changes since run-1, source only; `~/security-audit-skill/clutch/run-2/`). 0 confirmed, 4 leads, all re-checked by a second reviewer.
  Fixed: a second shared PDF could replace one waiting for its card; the signing tool's approval list could hide a repeated id inside a card; `extract.py` ran code from `clutch-data` on the
  machine with the signing key; a catalogue with the same time but other rules was accepted; a faked notification tap could skip setup. **Open until issue #35:** the 30 s relock uses a timer that
  stops during sleep (contract `sinceBoot()` is ready). Not yet covered (next audit): build settings and seed, bank links, prompt injection in the drafter. Advice: run `clutch-data` tools
  (`build_catalogue.py`, `crawl.py`) away from the account that holds `~/.clutch/catalogue.key`.
- **2026-12-09:** Founder asked for a "separate model" that keeps the card data full and current. Built: the daily crawl now also reads 16 banks' "all cards" pages and opens a
  GitHub issue for any new link (usually a new card). Not automatic: deciding it's a card and writing its rules from the bank's page, then the founder's approval. Drafting by an AI in CI
  would cost money per run; `pipeline/extract.py` (a local model) or a Claude Code session does it free. Also added: Kotak 811 Debit Card (the founder's own card).
- **2026-12-09:** Docs read for ideas not yet in the plan. Open founder decisions: the one-line promise ("set up right, then told when something changes"); a Lite APK and demo video
  for funding reviewers; the R2 one-time "card setup report". Marketing ideas not started: card pages for search (strategy §6.3), a rule-change post per bank update (M2, possible
  once the 5 approved updates are published), a Telegram channel.
- **2026-12-08 (night):** **Founder decided:** Gmail after 0.2.0 (`gmail-plan.md`); publish the 5 drafted bank updates (4 ICICI, 1 Kotak) once 0.2.0 is out.
  Google's limit without approval: 100 people per project for its whole life. So approval (about 6 weeks) must be in hand before early access passes 100.
- **2026-12-08:** Renewal advice compares a card with the person's **other cards**, not with zero: extra rewards + milestones reached + benefits marked as used, against the fee
  with GST. Offers and unused benefits don't count. No verdict under 60 days of payments.
- **2026-12-08:** **The founder has no credit card.** So credit card SMS, statements and points are first proven on the team's phones. Until then: Clutch Demo (sample cards) for the screens, and the founder's bank account for scan and pay and SMS.
- **2026-12-09: compliance review before the friends test.** Three reviews (Indian data-protection law, Play/Android policy, financial and ad-claim rules). Nothing blocks the free friends test. Fixed: masked names in kept SMS, delete-all clears the Gmail trial, notification ask after setup, privacy.md, deck. Screens: issue #37 (savings labelled as estimates, "not affiliated" line, privacy link, share card wording). Before money: published privacy policy with contact, terms, refunds, GST-inclusive price, easy cancel. Before Play: no checkout helper in the Play build, plus the SMS, Data safety and Financial features forms. DPDP core duties start about 13 May 2027 (dates unverified, from taxmann and YourStory). Not legal advice: a lawyer before launch.
- **2026-12-09: Fold Money (fold.money) studied** (from its FAQ, Oct 2026, and Zerodha's post; the founder's YouTube video itself couldn't be read). Expense tracker and net worth app, Bengaluru, from the Devfolio team, backed by Rainmatter (amount not given), "2L+" users, 4.5 rating. Banks through Account Aggregator (it is a registered FIU), cards through Gmail alert emails, no SMS. Free Lite (up to 5 cards) and Plus at ₹349/month, ₹799/quarter or ₹999/year, lifetime ₹24,999, 7-day trial. Money: "mostly from subscriptions", plus partner referrals (Ditto insurance advice, ZET card recommendations). Does not pick a card before paying or price bank rule changes: **adjacent, not a direct competitor; a likely future one** since it already reads every card. Ideas worth taking for later: a generous free tier with a clear paid line, a refund promise tied to the service working, a lifetime "Believer" plan for early fans, a public changelog and Discord/Reddit for testers. Sources: https://fold.money/faq , https://zerodha.com/z-connect/rainmatter/introducing-fold , https://fold.money/blog/price-of-free-software
- **2026-12-09: how Fold tags payments** (its FAQ and blog posts "introducing-f1" 2022, "automating-transaction-tagging" 2024, "making-of-refund-center" 2026). Automatic: an engine ("F1") recognises the merchant and puts each payment in one of 38 categories. It learns from the user: editing a payment's merchant or tag changes later payments from that merchant (2024: moved from rules to matching against the user's own past tags; adds "a verification step" for known-ambiguous patterns, not described). Users can change any tag and "set rules for merchants". Transfers between your own accounts and credit-card bill payments are left out of spending, the bill payment "linked to its bill automatically". Refunds: a Refund Center on each payment; refunds reduce the original purchase in order, can match across accounts and cards, and matched refunds leave spending. No public page describes a review queue. **Founder, 12-09: follow this for Clutch's tagging, and ask the user whenever a payment is doubtful instead of deciding.** Sources: https://fold.money/faq , https://fold.money/blog/introducing-f1 , https://fold.money/blog/automating-transaction-tagging , https://fold.money/blog/making-of-refund-center **Built 12-09 (on main, ships in 0.2.2):** doubtful payments become questions (`watchPaymentQuestions`), answers remembered per payee, refunds linked to purchases; screens issue #46.
- **2026-12-09: IdeaForge IF27 checked** (founder wants to apply). Imperial Entrepreneurs' (Imperial College London student society) pre-seed incubator, 3rd cohort, 3 months from January 2027, described as "deep tech", equity-free grant, VC access, workshops; 300+ applicants last time, finalists pitch at Antler. Applications opened 1 December. Not stated anywhere public: eligibility (Imperial affiliation?), location (likely London, in person), deadline, grant size. Fit looks weak unless it is open to non-Imperial, remote founders: ask entrepreneurs@imperial.ac.uk before spending time. Sources: https://luma.com/zpyu3tbp , https://www.imperialcollegeunion.org/activities/a-to-z/entrepreneurs
- **2026-12-09: Mergus Ventures checked:** a VC firm in Brazil (Latin America, some US), pre-seed to Series A, $100k–1M cheques; no India programme found (Tracxn, OpenVC). Not a fit. New student options found on the way, to check: MU Ventures founder fellowship for under-25s (up to ₹15 lakh in stages, https://ventures.mastersunion.org/dropout-fund) and the Tetr College / Pratham Mittal grant pool for 3rd-4th year students (Khaleej Times).
- **2026-12-09: Entrepreneur First (EF) Bangalore checked.** EF backs people, not ideas: apply alone, no idea or co-founder needed; full-time and in person in Bangalore. INR 3.6 lakh "Talent Investment" (no equity if no company forms), then up to $125k for 8% (post-money SAFE), plus an optional $125k if the team moves to San Francisco. Two Bangalore programmes: **AI Infra** (compute, databases, compilers, models; Feb 2027, apply by 14 Dec 2026 for round 1 of 2), not Clutch's field; **general Winter 2027** (apply by 4 Jan 2027 for round 3 of 4), the right one. Student eligibility not stated; full-time from February clashes with a final semester. Clutch is the proof of "built products"; EF may steer toward a co-founder and a different idea. Sources: https://www.joinef.com/faqs/bangalore/ , https://apply.joinef.com/

### Sources for section 4b and M1
- TRAI on automated calls: https://telanganatoday.com/trai-tightens-anti-spam-rules-brings-ai-detection-and-robocalls-under-framework ; 140 series: https://www.trai.gov.in/sites/default/files/2026-11/PR_No158of2026.pdf (read through search summaries, not in full)
- Play testing rule: https://support.google.com/googleplay/android-developer/answer/14151465
- **2026-12-10: Indian fintech watchlist, first pass** (founder: keep watching funded Indian fintechs and take what helps Clutch; Fold entry above is the model). Funding from press reports; aggregator-only figures marked.
  - **Scapia** (travel credit card, Federal Bank/BOBCARD, Visa + RuPay on one card): $63M led by General Catalyst, May 2026, valuation >$500M; prior $40M Series B, Apr 2025. *For Clutch:* candidate card for "cards you don't have yet" (travellers); add to the catalogue from its own pages.
  - **Kiwi** (RuPay credit card on UPI): $24M Series B, Aug 2025 (Vertex); EMI on UPI launched Oct 2025; spent ₹19 per ₹1 earned in FY25 (Inc42). *For Clutch:* catalogue the card; detect UPI EMIs for EMI tracking; shows rewards-led growth is costly (Clutch has no server cost).
  - **POP** (UPI app with brand-funded "POPcoins", claims 2% back; Yes Bank RuPay card): Razorpay took a majority stake for $30M, Jun 2025; claims 1M monthly transactors. **super.money** (Flipkart UPI app, cashback): ~$50M from Flipkart, ~$3M monthly revenue (Oct 2025). *For Clutch:* the UPI app's own cashback can beat the card choice; Scan & pay could compare UPI apps too, only from offers on their own pages.
  - **Oolka** (AI credit assistant: bureau score, utilisation and EMI alerts, credit builder): ₹130 Cr Series A led by Accel, Apr 2026 (₹730 Cr valuation); $7M seed Sep 2025. A Dec 2026 $45M Series B appeared in one search summary only: unverified. *For Clutch:* a card-utilisation alert (Clutch already reads available limit from SMS); earns commission on cards and loans, the same model as Clutch's card suggestions.
  - **Credilio** (FD-backed credit cards): ₹100 Cr Series A, Apr 2026 (aggregator report). *For Clutch:* secured cards as a suggestion for people with no card or a thin file.
  - **Cautions:** Uni Cards in talks for a down round (~70% lower), new loans stopped (Mar 2026); Jupiter raised ₹115 Cr from existing investors, aims to break even in 24 months (Oct 2025). Lending-led models are fragile under RBI rules; Clutch stays out of lending.
  - Not relevant: Trackk (investing), Knight Fintech (B2B), CRED (late stage).
  - Sources: https://www.scapia.cards/newsroom/scapia-raises-63-million-led-by-general-catalyst-existing-investors-peak-xv-partners-and-z47-participate , https://techcrunch.com/2026/05/20/indian-travel-fintech-scapia-more-than-doubles-valuation-to-over-500m-in-a-year/ , https://www.vertexventures.sg/news/fintech-startup-kiwi-raises-24mn-in-series-b-funding-led-by-vertex-ventures-sea-and-india , https://inc42.com/?p=539916 , https://www.business-standard.com/amp/companies/start-ups/fintech-kiwi-launches-interest-backed-emi-on-upi-125100300991_1.html , https://inc42.com/?p=518374 , https://techcrunch.com/2025/10/29/flipkarts-super-money-teams-up-with-kotak-bank-to-make-indias-free-upi-payments-pay , https://entrackr.com/exclusive/exclusive-oolka-raises-rs-130-cr-in-series-a-led-by-accel-at-rs-730-cr-valuation-11760159 , https://inc42.com/?p=535397 , https://www.angelone.in/news/unlisted-companies/fintech-startup-uni-new-funding-round-planned-at-70-lower-valuation-amid-sector-challenges , https://yourstory.com/2025/10/bengaluru-fintech-company-jupiter-money-funding-mirae-asset-beenext-3one4-capital

- **2026-12-11: ICICI ends SMS alerts for electronic payments of ₹500 and below from 7 January 2027;** email alerts continue for all amounts. Confirms Gmail (0.3.0) as the next big item. Source: https://www.icici.bank.in/content/dam/icicibank/india/managed-assets/docs/pdf/website-notice.pdf
- **2026-12-19: payment reading simplified (founder: "don't overengineer").** Bench result: a 3 MB TF-IDF model got 86% on the founder's Kotak emails, MiniLM 59-66% (overfit made-up text), small LLMs 17-63% at ~3 s a message: none beats rules plus checks, and an AI model can't prove an amount. Real problems found instead, all fixed with tests: (1) statements stopped at "add the account first" when no bank account was added: Clutch now adds it from the statement (bank from its IFSC code) or fills in the number of an account added without one; (2) six email bugs from 12 real Kotak email kinds (payee "… under", UPI credit naming the user's own account, Credit Alert account number, payment gateway "raise a dispute" as payee, "credited against your Debit Card transaction" not seen as a reversal, an autopay dropped because it said "without OTP"); (3) ₹1/₹2 card-check holds now pair with nameless bank reversals (same bank, same amount, 10 days); (4) statement "CHRG:" rows are "Bank charges", "UPICRADJ" counts as money back. Card statements already count a credit as a refund only when it says so, so no extra identity check.
- **2026-12-19: full test pass, fuzzing and mutation testing (founder asked).** All non-screenshot tests pass; data layer 88-97% line coverage, engine 80-100% (screenshot tests are Antigravity's and skipped by `make check` on purpose). Fuzzing (160,000+ mutated SMS/emails, statements, QR codes, text built to freeze a parser; plus 600 messages per seed through the whole app, screens and a backup round trip) found 3 bugs, all fixed: a QR with a broken character code crashed the scanner; "Rs.0.00 debited" and "0.00" statement rows became ₹0 payments. Both fuzz tests now run in `make check`. Mutation testing (338 planted bugs in the engine): tests caught 63% before, 68% after 11 new boundary tests (due today, exact minimums, once-per-person offers, 80% cap alert, fixed/variable split, subscriptions, milestone rule changes). No behaviour was wrong at those boundaries; they just weren't checked. Most remaining misses are harmless (0 vs 1 paisa). Share target, backup restore, SMS receiver and the Gmail sender check reviewed: sound.

