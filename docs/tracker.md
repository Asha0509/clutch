# Clutch: strategy tracker (start here)

One place for **decisions, gaps, tests and research**. Details live in the linked files; this file says where things stand.
Last updated: 2026-12-07.

**Rule for every session:** whenever something is decided, researched, tested or disproved, update this file in the same session.
Never delete an old decision or a wrong claim: mark it replaced and say why. Technical state stays in `docs/session.md`.

## 1. Where we are

- **Stage:** team beta on v0.1.6. 0.1.7 (accuracy screen) is pushed by Antigravity, not yet reviewed or released.
- **Biggest unknown:** will strangers pay, and have a reason to *keep* paying?
- **Odds on today's plan:** ~4% of becoming a small paying business (our judgement, `funding-readiness.md` B2).
- **Next decision point:** after test T2 (five strangers).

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
| P1 | Accuracy has no real figure | Review and release 0.1.7; team imports 2-3 statements per points card | Claude Code, team | open |
| P2 | Engine can lose to a simple card-per-shop note (up to ₹1,237 a year in simulation) | Fix milestone chasing; keep the simulation as a test | Claude Code | open |
| P3 | 0 bank changes loaded, though this may be the main reason to stay | Load recent ones for T2's cards first | Claude Code | open |
| P4 | No gains report | By hand for T2, then build the screen if T2 passes | Claude Code, Antigravity | open |
| P5 | Doesn't say which cards to keep, drop or get, net of fees, in one place | Include in the hand-made reports | Claude Code | open |
| P6 | Thin coverage: 8 HDFC, 6 Axis, 4 SBI Card, 3 ICICI of 69 | Add what T2's people hold, then the popular ones | Claude Code | open |
| P7 | Statement import ignores points per transaction | Ask testers if their statement shows them | Team | waiting |
| P8 | 57 merchants, none with a merchant code | Only if the shop map goes ahead | Claude Code | open |
| P9 | PDF points reading tested only on made-up text | Real statements on testers' own phones | Team | waiting |
| P10 | Security: unsigned catalogue, widget amounts visible, 4-digit PIN, no "wrong suggestion" button | Before strangers use it widely | Claude Code, Antigravity | open |

### Marketing and distribution
| ID | Gap | Next step | Who | Status |
|---|---|---|---|---|
| M1 | Hard to install (Play Protect) | Play testing track after the team beta | Founder | waiting |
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
| F1 | No founder story | Write down: why you, why this, what you've learned | Founder | open |
| F2 | No deck | After T2, with real numbers | Both | open |

## 4. Tests

| ID | Test | Pass mark | Result |
|---|---|---|---|
| T0 | Simulation: does Clutch beat other ways of paying? | Beats the simple note | **Failed on that** (about ₹0 at ₹50,000 a month); **passed** against one ordinary card (+₹6,895). 2026-12-07 |
| T1 | Team beta, 2 weeks | `beta-test-plan.md` §5 | Running |
| T2 | Five strangers, hand-made reports, ask for money | 3 of 5 gain ₹1,800+, 1 pays | Not started |
| T3 | Thirty strangers, three plans | Typical gain ₹1,800+, 6 of 30 pay | Not started |
| T4 | Same cards through Zenidhi and SaveSage | We name one thing we do clearly better | Not started |

**If T2 fails:** change the promise or the customer once and repeat it. If it fails again, stop building and decide whether to continue.

## 5. Decisions

| Date | Decision | By | Status |
|---|---|---|---|
| 12-07 | Publish the Full app only; Lite stays in the code | Founder | Active |
| 12-07 | Thorough team beta before the Play Store | Founder | Active |
| 12-07 | 0.1.7 waits for the accuracy screen | Founder | Screen pushed; ready to review |
| 12-07 | Opt-in anonymous sharing with rewards is the moat direction | Founder | Active, long term |
| 12-07 | No card commissions | Founder | Active. Not promised publicly as "never" until T3 |
| 12-07 | ₹999 a year | Proposed | Replaced: founder judged it too high |
| 12-07 | Monthly, quarterly and yearly plans | Founder | Active. Prices ₹79 / ₹199 / ₹599 are ours to test |
| 12-07 | Paytm-style payments model | Founder's idea | Advised against (licence, thin margin); founder hasn't confirmed |
| 12-07 | New promise: "set up right, then told when something changes" | Proposed | **Waiting for founder** |
| 12-07 | Order in section 2, and T2 before more building | Proposed | **Waiting for founder** |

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
| What the team tests | `docs/beta-test-plan.md` |
| Technical gaps and catalogue to-dos | `docs/gaps-and-next-steps.md`, `clutch-data/catalogue/GAPS.md` |
| Technical state, how to build and release | `docs/session.md` |

## 8. Log

- **2026-12-07:** v0.1.6 released. Researched Play policy, rivals, business model, moat, market size. Set test prices. Built accuracy
  (engine and data). Ran the simulation and stress test. Created this tracker.
