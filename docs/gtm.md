# Go-to-market plan

Founder's plan, 2026-12-08. Items marked **[P]** are our proposals, not yet agreed. Status of each step: `todo.md`, "Launch steps".

| Step | Who | What happens | Move on when |
|---|---|---|---|
| 1. Finish the app | Claude Code, Antigravity | The planned features, release by release (`todo.md` A) | Full check passes, and scan and pay works on a real phone |
| 2. Home test | 2-5 people we know who have credit cards | 1-2 weeks of real use, feedback every day | **[P]** No wrong card left unexplained, nobody's payments lost, and most still open it in week 2 |
| 3. Voice agent | People who agreed to be called | Asks about need and price, offers early access by link (`tracker.md` §4b) | **[P]** Enough people ask for the link to fill the first 25 places |
| 4. Paid early access | Up to 500 people, ₹80-100 once (working figure ₹100) | Told the launch date up front. Lifetime access, no subscription ever | **[P]** In groups: 25, then 100, then 500, each once the last group is using the app |
| 5. Play Store | Everyone | Paid for by step 4. Free and Plus plans | |

**Prices after launch:** Free, ₹79 a month, ₹199 a quarter, ₹599 a year. Early-access members never pay these.

## Money
- 500 x ₹100 = ₹50,000 before payment fees and any tax.
- Play costs $25 once, so it doesn't need 500 people. An Apple account is $99 a year and there is no iPhone app.
- Lifetime for 500 people gives up at most 500 x ₹599 = about ₹3 lakh a year, if all would have paid. Fine for a small, fixed group; never reopen it.
- It proves strangers pay *something*. It doesn't prove they would pay ₹599 every year: T3 in `tracker.md` still tests that.

## Before taking a rupee [P]
- A launch date we can keep, and a full refund if it slips or they ask.
- "Lifetime" in writing: Clutch Plus for as long as Clutch runs.
- Privacy policy, refund terms, a payment account, and a CA on tax and whether a company is needed (R4).
- Verified login (P21) with a "lifetime member" mark, or anyone could type a member's email.
- The security review of login, server and admin, before 0.2.0 goes to testers.

## Rules for the voice agent and the page [P]
- The agent never takes payment or "verifies details": an unknown AI call about credit cards that asks for money sounds like fraud. It asks permission to send a link.
- Only an email is needed. Never card numbers, OTP, PAN or Aadhaar.

## To check again before step 5
- Google's India post describes letting people log in to use something paid for elsewhere, without a service fee
  (https://blog.google/intl/en-in/products/platforms/sustaining-google-play-as-a-valuable-partner-to-indias-app-ecosystem/). It is from 2023.
- Play's rules on SMS and Accessibility (SPEC §9). **The app we sell early access to may not be allowed on Play unchanged**, so settle this before step 4.
