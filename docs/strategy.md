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

## 4. Business model (researched 2026-12-07; replaces the earlier version and its 5% assumption)

**Conclusion: a premium yearly membership for people with 3+ cards and high spending, sold on total rupees gained, with a
refund guarantee. Test at ₹79/month, ₹199/quarter, ₹599/year (`docs/business-case.md`; ₹999 was judged too high). No commissions for now. Do not rely on mass-market subscriptions.**

### 4.1 Evidence
- **Few Indian users pay.** Median app in India/South-East Asia: 0.7% of installs pay within 35 days (another cut of the same
  report: 1.4%); top quarter of apps: above 1.9%. Median yearly price there on Google Play: $14.64. Only ~28% of yearly
  subscriptions are still active after a year (all regions). Source: RevenueCat 2026; not finance- or India-only.
- **A small group pays well.** PointsFly: ₹399/month or ₹2,999/year, full refund if tracked value stays under ₹14,995
  (conditions apply); claims 8,000+ users, paying number unknown. SaveSage sells Pro / Elite (human expert) / Private.
- **The funded rival does not live on subscriptions alone, as far as we can see.** SaveSage also offers loans, insurance,
  gift cards and bill payment. Its split is not public. Claimed $1.1M run rate (Sept 2025); a company-data site shows FY25 revenue of ₹26 lakh.
- **"No commissions" is not unique.** Zenidhi says: no affiliate money, no referral fees, no bank arrangement; free now, flat fee later.
- **Missed points alone look too small to sell.** They happen (TechnoFino threads for HDFC, SBI Card, RBL), but the one
  measured case found was 229 points over four months. One forum case proves little, but it argues against building the price on it.
- **Success fees are awkward.** Rocket Money (35-60% of savings) moved bill negotiation into a flat membership on 2026-11-02.
- **The target group exists:** 5.2 crore cardholders, 22% with three or more cards = ~1.1 crore people (TransUnion CIBIL, March 2026).

### 4.2 The numbers
After 18% GST (once registered) and a 15% store fee. ₹ lakh in year one per **1 lakh installs**:

| Yearly price | We keep per payer | 0.7% pay | 1.9% pay | 3% pay | Payers for ₹1 crore |
|---|---|---|---|---|---|
| ₹499 | ₹359 | 2.5 | 6.8 | 10.8 | 27,800 |
| **₹599** | ₹431 | 3.0 | 8.2 | 12.9 | 23,200 |
| ₹999 | ₹720 | 5.0 | 13.7 | 21.6 | 13,900 |
| ₹2,999 | ₹2,160 | 15.1 | 41.0 | 64.8 | 4,600 |

Card commissions for comparison: ~₹9 lakh per 1 lakh installs if 20% stay active, 3% of those take a card, ₹1,500 each
(all three are guesses). Same order of size as membership, so giving them up is a real cost but not obviously fatal.

### 4.3 Models compared

| Model | Verdict | Why |
|---|---|---|
| Cheap mass subscription (₹499 or less) | No | Needs ~15 lakh installs for ₹1 crore even at top-quarter conversion |
| **Membership for heavy card users (₹599/year, monthly and quarterly options)** | **Main** | Fits a small group with much to gain; funds trust |
| Pay to see missed points | One feature, not the model | Amounts may be small and irregular |
| Share of money recovered | No | Hard to prove and collect; Clutch never moves money |
| Card commissions | Held back (fallback) | Real income; bends advice, and depends on banks |
| Loans, insurance, ads | No | Conflicts with the product; needs scale and partners |
| Payments (Paytm-style) | No | Thin margin, sponsor bank, huge volume |
| Plan for small-business owners | Test by interview | High card spend, can expense it; no evidence yet |
| Licensing the rules engine to other apps | Later | Needs more cards and dated rules. Never to card issuers without disclosing it |

### 4.4 The offer
- **Free:** add cards, best card before paying, spends, due dates. Daily habit, and the reason to share.
- **Clutch Plus (₹79/month, ₹199/quarter, ₹599/year):** plan to reach milestones and fee waivers, keep/downgrade/close advice before each renewal, bank
  changes priced for you, statement check with ready-to-send claims, and a yearly "what Clutch gained you" report.
- **Guarantee:** (yearly plan) refund if Clutch doesn't show at least ₹1,800 of gains in the year. Count only gains that can be checked
  (fee waived, milestone reached, points credited, extra points versus the usual card), never "could have saved".
- Raise the price only if measured gains support it.

### 4.5 Test before building any payment feature
The team can't answer this: it is 1-5 people and they want Clutch to win. Find **30 strangers** with 3+ cards (TechnoFino, Reddit),
show each their own gains report, then offer the three plans for real money, refundable. Suggested pass marks (our judgement, not benchmarks):
- typical checkable gain is at least ₹1,800 a year; **and**
- at least 6 of 30 actually pay (saying "I would" doesn't count).

Pass: build Plus. Gains high but few pay: try the business-owner plan, or disclosed commissions with ranking that ignores them.
Gains low: the problem is the product's value, and no revenue model fixes that. **Announce no "never commissions" promise before this.**

### 4.6 What this means for funding
Membership alone can make a good small business; by itself it is a hard venture pitch. Investors will ask what comes second.
The honest answer today is "licensing or business owners, untested".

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
| **On the user's side against banks:** find points the bank didn't credit, prepare the claim, say "close this card" | Awkward for anyone paid by banks (CRED has a bank co-branded card). They *could*, but it costs them | **Zenidhi already takes no bank money**, so this separates us from CRED-type apps, not from Zenidhi |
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
5. Run the 30-stranger payment test (section 4.5) before building payments. No referral links for now.

### Sources
- Subscription benchmarks: https://www.revenuecat.com/state-of-subscription-apps
- PointsFly prices: https://pointsfly.ai/pricing ; SaveSage: https://savesage.club/ ; SaveSage FY25: https://www.thecompanycheck.com/company/savesage-solutions-private-limited/U66190HR2023PTC115950
- Cardholders: https://www.grabon.in/indulge/finance/credit-card-statistics/
- Missed points: https://technofino.in/community/threads/hdfc-bank-complaint-%E2%80%93-need-suggestions-on-next-steps.38119/
- Rocket Money fee change: https://help.rocketmoney.com/en/articles/2217739-how-much-does-rocket-money-cost
- Play fees in India: https://support.google.com/googleplay/android-developer/answer/13306652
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
