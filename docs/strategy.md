# Clutch: distribution, competition, business model, moat, marketing

Researched 2026-12-07. Figures from third-party press are marked as such; verify before putting them in a deck.

## 1. Play Store: can Clutch be listed with SMS + the checkout helper?

**SMS: probably yes, with review.** Google Play's "Use of SMS or Call Log permission groups" policy allows
non-default-SMS apps a *temporary exception*, "subject to Google Play review and approval", for listed core uses.
Two fit Clutch:
- **SMS-based money management** ("apps that track and manage budget"): READ_SMS, RECEIVE_SMS allowed.
- **SMS-based financial transactions** (UPI, verifications for financial transactions).

Conditions: SMS must be core functionality with no alternative; declare it in the Permissions Declaration Form;
"budgeting apps may not exfiltrate or share non-financial or personal SMS history" (Clutch already reads only
bank senders and keeps everything on the phone). Nothing India-specific; no removal date for these two rows.
Risk: approval is case-by-case and "temporary"; one developer reports a rejection for SMS auto-import. Indian SMS
expense trackers (Vrid, Needle, Koshly, Axio) are live on Play, so it is achievable.

**Checkout helper (Accessibility): possible but risky.** Non-accessibility use needs a Play Console declaration and a
standalone prominent-disclosure + consent screen; apps that autonomously initiate actions are prohibited. Clutch
only reads the amount and shows a bubble, so it fits the "declared non-accessibility use" track, but reviews are
strict and misuse risks account termination. Recommendation: **launch on Play without the helper** (ship the
`lite`-style manifest minus SMS removal), add it later in its own update once the SMS declaration is approved.

**Account Aggregator** is not a near-term alternative: only RBI/SEBI/IRDAI/PFRDA-regulated entities can be FIUs, so a
startup needs a regulated partner; credit-card data coverage via AA is unclear.

**Action:** create the Play developer account ($25), build a Play variant (SMS, no helper), fill the SMS declaration
under "SMS-based money management" with a demo video, start on the internal testing track.

## 2. Market

- ~123 million credit cards in force in India (July 2026, press reports of RBI data), growing ~10% a year;
  spends ~₹23.6 trillion in FY26.
- Every major issuer (HDFC, ICICI, Axis, SBI, Amex, IDFC, Scapia) cut or restructured rewards in 2026:
  new caps, MCC exclusions, spend thresholds for lounges, redemption fees. Rule churn is rising, which is Clutch's
  core value (knowing which rules apply to *you*, in rupees).
- Target user: people with **2+ cards** who care about rewards (the TechnoFino / Reddit crowd first, then
  mainstream multi-card holders). Size of this segment is unknown; it is a fraction of the 123M cards.

## 3. Competition

| Player | What it does | Threat to Clutch |
|---|---|---|
| **CRED** | Bill payment, rewards store, lending, insurance. FY25 revenue ~₹2,735 Cr, ARPU ~₹2,000 (press). Co-branded card with IndusInd. | Owns the "credit card app" mindshare, but monetises lending/commerce, not "use this card". Could add it any time. |
| **SaveSage** | AI card-rewards manager: tracks points, suggests the card, bill pay, credit score, paid plans with expert sessions. ~$1M pre-seed (Oct 2025); press: 200k users, $1.1M ARR (Sept 2025); its site now claims 7.5 lakh+ users. Has "Scan & Save". | **Closest and funded.** Proves investors fund this category and users pay. |
| **PointsFly** | Points tracking across banks, card suggestion, redemption for flights/hotels. | Direct overlap on points. |
| **Zenidhi** | Free; reads bank alert + statement emails via Gmail (read-only). Best card before paying, missed ₹ per swipe, points matched to statements, 182 cards. | **Closest on accuracy**, and ahead on card coverage. Gmail route avoids the SMS policy. |
| **INRIQ, CardNitty** | Enter amount + category, get the best card. | Manual calculators; weak on caps/your spend. |
| **CardSaathi, PointsMax, CardTrail, BestCC** | Guides/calculators, often affiliate-driven. | SEO competition, not product. |
| **SMS expense trackers** (Axio, Vrid, Needle, Koshly) | Auto-track spends from SMS. | Own "where did my money go"; don't optimise cards. |
| **Paisabazaar, BankBazaar** | Card marketplaces. | Own card-switch intent and affiliate revenue. |
| **TechnoFino forum** | Enthusiast community, first to report devaluations. | Not a competitor: the launch channel. |

**What is and isn't different (re-checked 2026-12-07 against rivals' own pages; none of their apps were tried):**

| Clutch claim | Who already has it |
|---|---|
| Best card right before paying | SaveSage ("Scan & Save"), CCReward, Zenidhi. **Not unique.** |
| Points checked against the bank statement | **Zenidhi does this**, row by row. It publishes no accuracy percentage ("can't source one honestly yet"). |
| Dated card rules | Zenidhi: 182 cards, 21 banks. Clutch: 69 cards, 14 banks and **no dated rules yet**. |
| Bank changes priced in ₹ for you | Not mentioned on any page read. Clutch has the engine, but the catalogue holds **0 changes**, so users see nothing. |
| No account, no server | Not claimed by SaveSage or Zenidhi; CCReward says on-device but also syncs to iCloud. |

Do not say "only app that…" for the first three.

**Where Clutch is behind:** not on Play Store, no iOS, no redemption/travel booking, no bill payment, no users.

## 4. Business model (decided 2026-12-07: no card commissions)

**Rule:** Clutch takes no money from banks or card issuers: no referral commissions, no sponsored offers. Users pay.
This is what makes "we find the points your bank didn't give you" believable.

**What it costs.** Per 1,000 active users a year, all inputs are *assumptions to test*, not data (3% take a new card at
₹1,500 each; 5% buy Pro; 15% store fee):

| | Per 1,000 users a year |
|---|---|
| Card commissions given up | ~₹45,000 |
| Pro at ₹499/year | ~₹21,200 |
| Pro at ₹999/year | ~₹42,500 |

So at ₹499 we'd earn about half as much; at ₹999 about the same, if 5% still buy. ₹1 crore a year after store fees needs
~23,600 payers at ₹499, or ~11,800 at ₹999 (2.4 lakh users at 5%).

**Pricing to test: pay after proof.** Free: suggestions, tracking, alerts. Clutch also checks statements for free and
shows how much the bank missed. Pro unlocks which payments were short and the ready-to-send claim. Nothing missed = no
reason to pay, so the price is always set against money found.
Later, if users ask: family plan; a plan for freelancers and small businesses with several cards.

**Not doing:** commissions, sponsored offers, lending, selling user data. Licensing the shared earned-here map would need
contributors' explicit consent and must not be assumed as income.

**Biggest risks:** (1) banks may rarely miss points, which would leave little to sell; (2) Zenidhi checks statements for free.

**Decide from the beta:** ₹ missed per tester per year, and how many would pay ₹499 / ₹999. If the typical amount missed is
below the price, subscription alone won't work and the model must change **before** public launch. Adding commissions
after promising none would cost more trust than never promising.

## 5. Moat (rewritten 2026-12-07)

**Today: none.** Features, the card catalogue and the scanner can all be copied, and the catalogue repo is public.

**Best candidate: a record of what payments actually earned.** For each merchant x card x way of paying: did the bank
really give the points? Bank terms don't answer this, because it depends on the merchant code the payment went
through. It can't be scraped or written by an AI; it only comes from real payments, over time.

- *Why Clutch could build it:* it can see the QR (payee ID and, when present, merchant code), the bank SMS and the
  statement for the same payment. Email-based apps see only the last two.
- *Why it compounds:* each confirmed result improves the next person's suggestion at that merchant.
- *What blocks it:* Clutch collects nothing, so today every phone learns alone. **The "no server" promise and this moat
  conflict.** It needs opt-in sharing of anonymous facts: merchant, code, card product, payment type, month, earned or not.
  No amounts, dates, names or card digits, and nothing published until several people report the same merchant.
- *What could kill it:* (1) statements may show only monthly totals, which can't be tied to one merchant; (2) QR codes
  may lack a merchant code or differ from the shop's card machine; (3) a rival with far more users could start later and
  catch up, so depth in one niche matters (e.g. RuPay credit cards on UPI).

**Supporting asset: dated history of bank terms.** The crawler has saved bank pages daily since 2026-12-01. Nobody can
go back and collect those days later (web archives cover some). Small today; worth more each month. It is public now.

**Not moats:** on-device privacy (a trust advantage), accuracy checks (Zenidhi has them), UI, AI, number of cards.

**Test before building (during the beta):**
1. Per bank: does the statement show points per transaction? (Testers answer yes/no; no need to share the statement.)
2. Scan 50 real shop QRs: how many carry a usable merchant code?
3. Ask testers: would you share anonymous "this shop earned / didn't earn" facts?

Go if at least two major banks show points per transaction and most testers say yes. Otherwise drop it.

### 5.1 Direction agreed 2026-12-07: opt-in sharing, with rewards

**Rewards.** Reward a *confirmed new fact*, not sign-up or volume (those attract fakes). Start with free Pro time: it costs
no cash and can be granted on the phone. Cash/cashback later, if needed: paying someone needs their UPI ID, which must never
be stored with what they shared. A fact counts only after several independent phones agree.

**Privacy and law (needs a lawyer before launch).** DPDP consent must be "free" and "unconditional"; whether a paid reward
meets that is unanswered. The app must work fully without sharing. A small shop's UPI ID can be a person's phone number,
so it may be personal data: share only business IDs. Main DPDP duties reportedly start 13 May 2027.

**What bigger rivals would find hard, by reason:**

| Edge | Why hard for them | Weak point |
|---|---|---|
| **Earned-here map** for shop QRs (section 5) | Needs time and real payments; email never contains the QR | UPI apps see every QR and could build it; they lack other banks' statements |
| **On the user's side against banks:** find points the bank didn't credit, prepare the claim, say "close this card" | Awkward for anyone paid by banks (CRED has a bank co-branded card). They *could*, but it costs them | Holds only while we take no bank money (section 4). SaveSage's and Zenidhi's income is unknown |
| **Dated history of bank terms** | Past days can't be collected later | Short so far, and public |

**Gaps in Clutch that block this:**
1. Statement import drops points per transaction, so it can't tell *which* payment was short.
2. Merchant table: 57 merchants, none with a merchant code.
3. No bank changes in the catalogue, so claims can't be judged against the rules on the payment date.
4. No way to share anything, even by choice.
Already in place: each scanned payment keeps the shop's UPI ID, merchant code (if the QR has one), card and SMS match.

## 6. Marketing (₹0–low budget first)

1. **Devaluation alerts as content.** Every bank rule change → a short post: "what this costs a typical ₹50k/month
   spender", generated from the engine. Post on TechnoFino, Reddit credit-card communities, X, LinkedIn. This is the
   cheapest, most credible channel and showcases the wedge.
2. **Community launch:** beta for TechnoFino/Reddit power users; they give feedback, SMS samples, and word of mouth.
3. **SEO pages from the catalogue:** one page per card ("HDFC Millennia: rules, caps, best uses", with sources), and
   "best card for Swiggy/Amazon/fuel" pages. Generated from `catalogue.json`, so they are cheap and always current.
4. **Built-in sharing:** the "Clutch saved me ₹X" share card (exists) + referral reward (1 month Pro for both).
5. **Finfluencers:** a few personal-finance creators with a "saved ₹X in a month" demo; pay per install later.
6. **Telegram/WhatsApp channel** for rule-change alerts, linking back to the app.

## 7. What to do next (in order)

1. Play developer account + SMS declaration + internal testing (unblocks installs, the #1 risk).
2. 30-user pilot with the PLAN.md pass marks; measure ₹ saved per user and willingness to pay.
3. Accuracy screen (predicted vs statement); publish per-card accuracy.
4. Devaluation-alert content engine + 2 community posts per week.
5. Decide Pro pricing from pilot data (section 4). No referral links.

### Sources
- Play SMS policy: https://support.google.com/googleplay/android-developer/answer/10208820
- Play Accessibility policy: https://support.google.com/googleplay/android-developer/answer/10964491
- AA FIU eligibility: https://unacores.github.io/unaport-docs/fiu_onboarding , https://docs.setu.co/data/account-aggregator/licenses-and-go-live/go-live
- Cards in force: https://www.pw.live/gyaane/exams/india-adds-1-26-million-credit-cards-july-2026-spending-rises , https://www.angelone.in/news/personal-finance/india-s-credit-card-spending-crosses-23-62-trillion-in-fy26-as-digital-transactions-boom
- Reward cuts 2026: https://www.5paisa.com/blog/credit-card-rewards-india-changes
- CRED FY25: https://entrackr.com/news/cred-reports-rs-2735-cr-revenue-in-fy25-operating-losses-fall-51-11058243
- SaveSage: https://www.ciol.com/funding-acquistion-merger/savesage-raises-1-million-to-expand-ai-driven-credit-card-rewards-platform-10609251 , https://indianstartupnews.com/funding/ai-powered-personal-finance-startup-savesage-raises-1-million-in-a-mix-of-debt-and-equity-10606205
- Competitors: https://pointsfly.ai/blog/best-credit-card-manager-apps-india , https://zenidhi.com/ , https://inriq.in/ , https://cardnitty.com/
- SMS trackers on Play: https://play.google.com/store/apps/details?id=in.vrid , https://play.google.com/store/apps/details?id=com.needle
- Play rejection report: https://dev.to/zeta_byte/ive-been-working-on-a-personal-finance-app-called-finvantage-and-i-recently-hit-a-roadblock-4mjh
- Referral payouts: https://gromo.in/blog/15-best-credit-card-affiliate-programs-in-india , https://www.cuelinks.com/blog/best-credit-card-affiliate-programs/
