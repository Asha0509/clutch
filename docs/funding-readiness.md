# Clutch: funding readiness (gaps, next steps, stress test)

2026-12-07. Market size, prices and pilot stages: `docs/business-case.md`. Rivals and moat: `docs/strategy.md`.
Part A is the gap review as given. Part B stress-tests it; **where they disagree, Part B wins.**

# Part A. Gaps and next steps

**Yes for idea-stage money: filling these gaps would make Clutch a credible pitch to angels, accelerators and grants. Probably not
for a real pre-seed round,** because that usually needs proof from outside users, and product work can't replace it. This is a
judgement, not a guarantee.

## A1. The gaps that matter, in order

| # | Gap today | What to change | Who |
|---|---|---|---|
| 1 | **The pitch is spread thin.** Scanner, spends, offers and alerts are all things rivals have | Lead with one promise: **"Know what your cards really earned you, and what to do next"** | Founder decides |
| 2 | **No single screen proves our value** | A **gains report** from the last 180 days: checked gains, missed gains and the next 3 actions | Claude Code, then Antigravity |
| 3 | **Bank changes priced for you is empty.** None of the rival pages read mention this, but we have 0 changes loaded | Add real recent changes with dates, from the banks' own notices | Claude Code |
| 4 | **Thin coverage of the big banks:** 8 HDFC, 6 Axis, 4 SBI Card, 3 ICICI | Add their most popular cards | Claude Code |
| 5 | **No real accuracy figure** | Release 0.1.7 and import real statements | Claude Code, then the team |
| 6 | **Hard to install** | Play Store testing track, when ready | Founder, with help |
| 7 | **No founder story or deck** | Why you, why now, what you've learned, and what the money is for | Founder, with help |

Gaps 2 and 3 would change a demo the most. An investor could watch Clutch read six months of history and say: *"You missed this
much. This bank change will cost you this much a year. Do these three things."*

## A2. What to leave out for now
- **The shop map:** show it as the long-term vision, not something built.
- **Payments, loans, iPhone and the Lite version.**
- **The checkout helper:** it adds Play Store risk and isn't the core promise.
- **More screens:** the app already has enough.

## A3. What each stage needs

| Stage | What it takes | Where we are |
|---|---|---|
| **Prototype** | It works in a demo | Done |
| **Idea-stage funding** | Sharp promise, strong demo, founder story | Gaps 1-5 and 7 |
| **Real MVP** | Strangers can install it, and it works on their phones | Gap 6 and the team beta |
| **Pre-seed** | Strangers use it and some pay | The 30-person test |

**The 30-person test needn't finish before pitching starts.** Even 5 strangers with real gains reports would make the pitch much
stronger. Start talking to people on TechnoFino now, while we build.

**The main risk:** the gains report may show that people gain very little. Better to learn that now than after raising money.

## A4. Proposed order (before the stress test)
1. Release 0.1.7 (Antigravity has pushed the accuracy screen: review, merge, publish).
2. Add real bank changes and the missing popular cards.
3. Build the gains report.
4. Write the pitch deck once the report shows real numbers.

# Part B. Stress test

## B1. Does Clutch gain people money? (simulation, 2026-12-07)

**Method.** The real engine and catalogue (`2026.12.04-7`) over one simulated year, for six sets of three cards at three spending levels.
Counted: rewards, surcharges, fuel waivers, milestones and fee waivers actually reached. Not counted: limited-time offers, rent, UPI,
perks, card fees paid, bank rule changes.

Compared with: **ordinary card** = everything on the middle of the three; **best card** = everything on the best one;
**simple note** = "which card at which shop", worked out once from the rules and never changed.

Middle result of the six sets, ₹ a year gained by following Clutch:

| Card spend a month | vs ordinary card | vs best card | vs simple note |
|---|---|---|---|
| ₹25,000 | +3,809 | +652 | +195 |
| ₹50,000 | +6,895 | +2,138 | -36 |
| ₹1,00,000 | +17,418 | +5,869 | +832 |

Planning the whole year (best fixed plan a simple search found, ₹50,000 only) vs the simple note: **₹0 in four sets, +740 and +2,279 in two.**

**What it says**
1. The gain is real for people who use one ordinary card: at ₹50,000 all six sets beat the ₹1,800 target. Against the best card, only three of six do.
2. **Most of the gain is learned once.** After that, checking every payment adds almost nothing in a steady year. That is a reason to cancel.
3. Planning the year isn't the answer either. What can still justify paying every year is **what changes**: bank rules, offers,
   new cards, renewals. The simulation didn't cover these, so that is a hypothesis.
4. **Which cards you hold may matter more than which you use.** At ₹50,000 the six sets earned ₹12,528 to ₹23,693 with Clutch
   (before card fees, so a hint, not a result).
5. **Engine weakness.** Clutch did worse than the simple note in 8 of 18 runs (worst -₹1,237, others -₹8 to -₹707), and once worse than
   one card (-₹310). It scores one payment at a time and can chase milestones at the cost of better rewards.

**Limits.** The spending pattern, shop codes and card sets are assumptions. The note assumes perfect knowledge of the rules, which
few people have. Six sets are not a sample of users. Real histories may differ a lot. The script was a throwaway and isn't in the repo;
the spend split was Amazon 14%, Flipkart 8, Myntra 4, Swiggy 6, Zomato 4, Blinkit 6, supermarket 10, restaurants 7, fuel 8,
electricity 6, phone 3, MakeMyTrip 8, Uber 3, pharmacy 3, other shops 10.

### B1b. Wider run (2026-12-07, later): 40 random card sets with varied spending, per level

Current engine, ₹ a year:

| Card spend a month | vs best single card: average | vs simple note: middle / average | Worse than the note by over ₹50 | Worst case vs note |
|---|---|---|---|---|
| ₹25,000 | +644 | 0 / +415 | 9 of 40 | -1,459 |
| ₹50,000 | +2,045 | 0 / +947 | 13 of 40 | -1,979 |
| ₹1,00,000 | +6,280 | +188 / +1,864 | 11 of 40 | -1,532 |

**Reading:** for a typical set, Clutch still only matches the note. But the average is clearly above it, because a minority of people
(several milestones and caps) gain a lot. That minority may be the right customer. This softens point 2 of B1; it doesn't reverse it.

**Four engine fixes tried, none adopted.** They changed how much credit a payment gets for milestone progress: none once on pace (A); none
on pace but full when uncertain (B); half when on pace (C); none until the payment that completes it (D). A, B and D lowered the average gain
against both comparisons at every level. C was within ₹80 of today's engine and left about as many losses. A real fix probably has to
compare whole-period outcomes instead of adjusting one payment's credit.

### B1c. Unused and near-target cards (2026-12-08)

Tool: `packages/clutch_engine/tool/simulate.dart` (kept in the repo; two simulated years, 40 card sets per level, seeds 1 and 2 = 240 people).
Numbers compare engine versions only; don't quote them as gains. They also differ from B1 and B1b, which used a different script.

Clutch's average ₹ a year, with the 10 new milestone values, at ₹25,000 / ₹50,000 / ₹1,00,000 a month:

| Rule | Seed 1 | Seed 2 |
|---|---|---|
| **Today: nothing spent = 50% chance** | 5,830 / 11,536 / 24,772 | 6,331 / 12,032 / 23,747 |
| Zero spend: no credit | 5,633 / 11,394 / 24,117 | 6,302 / 11,746 / 23,086 |
| Chance from the last 90 days on that card | 5,707 / 11,330 / 23,962 | 6,344 / 11,812 / 23,173 |
| Last 90 days, only when nothing is spent yet | 5,631 / 11,411 / 24,116 | not run |
| No credit if all spending couldn't reach it | 5,823 / 11,524 / 24,454 | not run |
| Plan the period (best of three settings) | 5,635 / 11,527 / 23,889 | not run |
| Near targets count for more (all) | 5,864 / 11,378 / 23,874 | 6,304 / 11,875 / 23,221 |
| Near targets count for more (from 75%) | 5,844 / 11,414 / 24,162 | 6,304 / 11,961 / 23,607 |

- **None adopted.** A few are ahead by up to ₹34 at ₹25,000; all are behind at the two higher levels.
- **People whose spending Clutch can't see** (no SMS, statements or "Spent so far"): "no credit" loses to the simple note far less often (21 of 240 people, today 61) but
  earns less on average at every level. A real trade-off; revisit with testers.
- **The 10 milestone values** add ₹87 to ₹632 a year when spending is tracked. When it isn't: -₹36 to +₹386.

## B2. How likely is failure?

**These are judgements, not measurements.** They are there to compare risks, not to quote.

| Outcome | Our estimate |
|---|---|
| Team beta ends with a working app | ~80% |
| ...and strangers show ₹1,800+ of real gain | ~60% of those |
| ...and 6 of 30 pay | ~25% of those |
| ...and enough stay to make a small business | ~35% of those |
| **All four: a small, paying business on today's plan** | **~4%, so ~95% it doesn't get there** |
| Becomes a large, venture-scale company | ~1% or less |
| Raises some idea-stage money (grant, angel, accelerator) after Part A | ~15-25%, depends heavily on the founder story |

Outside reference: of ~3,250 Indian startups that raised seed money in 2015-2023, 25% raised a Series A within the study's
18-month window. Those had already been funded; Clutch hasn't.

"Fails as planned" isn't "worth nothing": the app, rules engine and card data exist, and the tests below cost weeks, not years.

## B3. What could kill it, worst first

| # | Risk | How likely | Cheapest test | Stop or change if |
|---|---|---|---|---|
| 1 | **People learn the rules once and leave** | High | Ask strangers after their report: "what would you pay for next month?" | Nobody names anything that recurs |
| 2 | **Few pay** (regional median 0.7-1.4% of installs) | High | Take refundable money from strangers | Fewer than 6 of 30 pay |
| 3 | **Free rivals are good enough** (Zenidhi: free, 182 cards) | High | Install Zenidhi and SaveSage, run the same cards | We can't name one thing we do clearly better |
| 4 | **Too small even if it works:** base case keeps ~₹16 lakh in year 3 | High | None; it's arithmetic | No believable second income |
| 5 | **People don't open an app before paying** | Medium-high | Team beta, week 2 | Under 3 checks a week |
| 6 | **Wrong advice breaks trust** (B1 point 5, unread PDFs, unknown shop codes) | Medium | Accuracy on real statements; fix the engine | Over 5% off on most cards |
| 7 | **Google refuses SMS access** | Medium | Play testing track declaration | Refused twice: email or PDF import only |
| 8 | **Card data can't be kept up by hand** | Medium | Time how long one month of changes takes | More than a day a week |
| 9 | **Law:** data protection, or advice that counts as regulated | Low-medium | One paid hour with a lawyer before taking money | Lawyer says stop |

## B4. What changes because of this

- **Promise:** from "best card every time you pay" to **"set your cards up right, then get told when something changes."**
  The scanner stays as a free feature. Hypothesis until strangers confirm it.
- **Bank changes move up** (gap 3): they are the main recurring reason to pay, and we have 0 loaded.
- **Add "which cards to keep, drop or get"** to the gains report. Net of fees, no commissions.
- **Monthly plan is riskier than it looked:** someone can pay ₹79, learn the setup and leave. Consider a one-time "card setup report" as a fourth option to test.
- **Don't build a whole-year planner.** The test doesn't support it.
- **Don't quote B1 to investors** as user savings. It is a simulation.

## B5. Revised order

1. **Release 0.1.7** (accuracy screen), so the beta can produce real numbers.
2. **Fix the engine weakness** in B1 point 5, with this kind of simulation kept as a test.
3. **Five strangers, reports made by hand,** before building the report screen. Compare against what they actually did. Ask for money.
4. **Decide:** if at least 3 of 5 gain ₹1,800+ and at least 1 pays, go on. Otherwise change the promise or stop. (Five people is a
   direction, not proof.)
5. Only then: bank changes at scale, more cards, the report screen, the deck.

For step 3, load only the cards and recent bank changes those five people need.

## Sources
- Indian seed to Series A: https://ventureintelligence.blogspot.com/2024/10/only-1-in-4-startups-graduates-from.html
- Conversion, rivals, Play policy: `docs/strategy.md` sources
