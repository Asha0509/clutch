# Clutch: business case (market size, pricing, proof of concept, pilot)

2026-12-07. **[F]** = sourced figure, **[A]** = our assumption. Detail and rivals: `docs/strategy.md`.

## 1. Plans to test (nothing is for sale yet)

| Plan | Price | Per month | We keep after 18% GST and 15% store fee |
|---|---|---|---|
| Monthly | ₹79 | ₹79 | ₹57 |
| Quarterly | ₹199 | ₹66 | ₹143 |
| **Yearly (shown first)** | **₹599** | **₹50** | **₹431** |

- All plans unlock the same things (Clutch Plus, strategy §4.4). Free stays useful on its own.
- **Why lead with yearly:** most monthly subscribers leave. At typical renewal rates **[F, all regions]** a monthly user pays for
  ~3.6 months in year one = ~₹280, against ₹599 up front. Gains like fee waivers also take months to appear.
- **Guarantee (yearly only):** refund if Clutch can't show ₹1,800 (3x the price) of checkable gains in the year.
- **The cost of going cheaper than ₹999:** ₹1 crore a year needs ~23,200 yearly payers instead of ~13,900.

## 2. Market size (yearly value at ₹599 per person)

| | Who | People | Value |
|---|---|---|---|
| **TAM** | Everyone in India with a live credit card **[F: 5.2 crore, March 2026]** | 5.2 crore | ~₹3,115 crore |
| **SAM** | Of those, 3+ cards **[F: 22%]** on Android **[F: ~92% of phones]** | ~1.05 crore | ~₹630 crore |
| **SOM, year 3** | What we might win: 2 lakh installs that year **[A]**, 1.9% pay **[F: where the region's top quarter of apps starts]** | ~3,800 payers | **~₹23 lakh** |

Year-3 range, new payers only (no renewals), all on yearly:

| Case | Installs that year [A] | Pay | Payers | Sales | We keep |
|---|---|---|---|---|---|
| Low | 50,000 | 0.7% [F: median] | 350 | ₹2.1 lakh | ₹1.5 lakh |
| Base | 2 lakh | 1.9% | 3,800 | ₹22.8 lakh | ₹16.4 lakh |
| High | 5 lakh | 3% [A] | 15,000 | ₹89.9 lakh | ₹64.7 lakh |

Caveats: TAM and SAM assume *everyone* would pay, which never happens. People with 3+ cards are probably likelier to own iPhones
than average, so SAM is on the high side. SAM also needs far better card coverage: the catalogue has 69 cards, 25 of them YES Bank,
but only 8 HDFC, 4 SBI Card and 3 ICICI.

**Reading it honestly:** the market is large, but our realistic share at this price is a small business. Bigger outcomes need at least one
of: much higher conversion, a higher-priced plan, business owners, or licensing. None is proven.

### Five-year projection (pitch deck slide 11; projection, not a result)

Installs a year **[A]**: 1,000 / 20,000 / 2 lakh / 5 lakh / 10 lakh (2027-2031). 1.9% of new installs pay **[F: top quarter starts here]**,
28% of the previous year's payers renew **[F: all regions]**, everyone on ₹599 yearly **[A]**. Sales include GST and store fees; no running costs.
Low = a quarter of the installs, 0.7% pay. High = 2.5x the installs, 3% pay **[A]**.

| Sales | 2027 | 2028 | 2029 | 2030 | 2031 |
|---|---|---|---|---|---|
| Low | ~0 | ₹0.2 lakh | ₹2.2 lakh | ₹5.8 lakh | ₹12 lakh |
| **Base** | ₹0.1 lakh | ₹2.3 lakh | ₹23 lakh | ₹63 lakh | **₹1.3 crore** |
| High | ₹0.4 lakh | ₹9.1 lakh | ₹92 lakh | ₹2.5 crore | ₹5.2 crore |

Weakest assumption: the jump from 20,000 to 2 lakh installs in 2029.

## 3. Potential: what is proven and what isn't

| Question | Status |
|---|---|
| Can it be built? | **Yes.** Working Android app, 69 sourced cards, rules engine with 200+ tests |
| Does it work on real phones, banks and UPI apps? | **Not proven.** Team beta |
| Is the advice right? | **Not proven.** Accuracy check ships in 0.1.7; no real figure yet |
| Does it gain people meaningful money? | **Not proven.** Proof of concept |
| Will strangers pay? | **Not proven.** Proof of concept |
| Will they keep using it? | **Not proven.** Pilot |
| Can it be hard to copy? | **Idea only.** Expansion pilot (shop map) |

## 4. The path: each stage must pass before the next

Times are estimates and start when the previous stage passes.

### Stage 1: team beta (2 weeks, 1-5 people). *Does it work?*
`docs/beta-test-plan.md`, exit criteria in its §5.

### Stage 2: proof of concept (4 weeks, 30 strangers). *Is it worth paying for?*
1. Recruit 30 people with 3+ cards we cover, from TechnoFino / Reddit. No friends or family.
2. They install and import 180 days of SMS (and two statements per points card), so there is history on day one.
3. Each gets a **gains report**: checkable gains and estimates shown separately.
4. Offer the three plans for real money, refundable. Record which plan they pick and why people refuse.

| Pass mark (our judgement) | |
|---|---|
| Typical checkable gain | at least ₹1,800 a year |
| People who actually pay | at least 6 of 30 |
| Points estimate vs statements | within 5% for most cards |

30 people only shows a direction: 6 of 30 could mean anything from roughly 1 in 10 to 4 in 10. They are also hand-picked, so
**never use this rate to forecast conversion from installs.**
Taking money needs a registered way to receive it, refund terms and a privacy policy. Settle those first.

### Stage 3: pilot (3 months, ~300 people, Play Store testing track). *Do they stay?*
| Pass mark | |
|---|---|
| Finish setup | 60% (PLAN.md) |
| Check before paying | 3+ times a week (PLAN.md) |
| Still active on day 30 | 15% (PLAN.md) |
| Monthly payers who renew once | 50%+ (typical on Android: ~58% [F]) |
| Pay without a personal conversation | 2%+ of installs |

### Stage 4: expansion pilot (6 months, one city, ~3,000 people). *Can it become hard to copy?*
One city, one niche: **RuPay credit cards on UPI at local shops.**
- Opt-in sharing of "this shop earned / didn't earn", rewarded with free Plus time.
- Clutch warns before paying: "3 people earned nothing here with this card."
- Goal: 1,000 shops, each confirmed by several phones, and measurably better suggestions where the map has data.
- Needs legal review, a small server and a change to the "nothing leaves your phone" promise (opt-in only).

### Later, only if stage 4 works
More cities, iPhone, a plan for business owners, licensing the rules and shop map (with contributors' consent).

## 5. One-paragraph version for a pitch

> India has 5.2 crore credit-card holders, and 22% hold three or more cards whose reward rules keep changing. Clutch tells them
> which card to use before they pay and checks the result against their bank statement. The app is built and in team testing.
> Next, we will find out whether 30 strangers gain enough to pay for it.

Don't add accuracy, savings or user numbers until stages 1-2 produce them.

## Sources
- Cardholders and 3+ cards (TransUnion CIBIL figures): https://www.grabon.in/indulge/finance/credit-card-statistics/ , https://www.angelone.in/news/economy/india-s-credit-card-users-increasingly-turn-to-multiple-loan-products
- Android share: https://gs.statcounter.com/os-market-share/mobile/india
- Conversion and renewals (India + South-East Asia combined; renewals all regions): https://www.revenuecat.com/state-of-subscription-apps
- Market proof, read 2026-12-07: cards and October spend https://www.medianama.com/2026/11/223-india-1-40m-credit-cards-october-2026/ , https://www.ibef.org/news/credit-card-spending-surges-20-to-us-25-87-billion-in-october-2026-amid-festive-season-rbi-data ; cardholders and 3+ cards https://www.businesstoday.in/personal-finance/banking/story/after-8-3-times-surge-in-outstanding-balances-is-credit-card-growth-now-plateauing-heres-what-a-new-report-shows-541790-2026-07-08 (CIBIL's own PDF blocks automated reading); December rule changes https://www.freepressjournal.in/business/credit-card-rules-change-in-december-sbi-adds-fees-as-rbl-restores-rewards ; 71% rarely or never track points (SaveSage's own users, 2025) https://savesage.club/blogs/savesage-credit-card-survey-2025
