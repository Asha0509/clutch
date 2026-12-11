# 0.2.4 team test: what we need as proof (for the founder)

Testers get `docs/release-notes-0.2.4.md` (the release page). This page is for you: what to collect, and where each number goes in the deck.

## Who
- At least **8 testers**, ideally 3+ who are **not friends or family** (the deck's weakest line is "friends are testing").
- Each holds **2 or more credit cards** and uses UPI. Note per tester: number of cards, banks, Gmail connected (yes/no).
- 14 days, starting the same day if possible.

## What to collect, and the bar

| Proof | Where it comes from | Bar we hope to clear | Deck slide |
|---|---|---|---|
| Testers who finished setup (cards + SMS or Gmail) | Ask on day 1; pilot stats `cards` | 7 of 8 | Traction |
| Active days in 14 | Pilot stats `daysActive` (day 14) | Half of testers on 7+ days | Traction |
| Checks before paying per week | Pilot stats `checksLast7Days` (day 7 and 14) | 3+ a week for half | Traction |
| Suggestions followed | Pilot stats `suggestionsFollowed / suggestionsShown` | 1 in 3 | Traction, Solution |
| "Was this suggestion right?" yes rate | Day-14 summary from each tester's answers + evening question 2 | 80%+ right | Solution |
| Payments recorded automatically | Debug report: SMS/email counts, unparsed count | 95%+ of bank SMS read | Solution |
| ₹ found per person | "Your Clutch report": saved over default + money left on the table | Median ₹150+ a month (≈ ₹1,800 a year, the deck's target) | Problem, Traction |
| Points accuracy | "How accurate is Clutch?" (needs 2 statements in a row) | Within 5% for 3+ cards | Solution |
| Would pay ₹599 a year | Day-14 question 3 | 2+ yes, 3+ maybe | Business model |
| Keep using | Day-14 question 1 | 5 of 8 | Traction |
| Two quotes | Evening notes, day-14 answers (with permission, first name only) | 2 usable lines | Problem or Traction |

Misses are useful too: if accuracy or "right" rate is low, we fix it before the deck says anything.

## What I need back from you (Claude Code)
1. Pilot stats text from each tester, day 7 and day 14 (paste as is).
2. Debug reports and unparsed SMS reports (I fix readers and add bank formats).
3. Every "wrong suggestion" report: shop type, suggested card, the card they'd use. I check each against the bank rules; wrong rules
   get fixed in the card data, a wrong engine choice gets a test.
4. Your Clutch report totals per tester (the two ₹ numbers), or screenshots.
5. Day-14 answers in one message per tester.

I then turn these into: a one-page results summary, the updated Traction slide (real numbers replace "friends are testing"), and fixes in
0.2.5.

## Your part, before day 1
- Add each tester's Gmail to the Google test-user list (Gmail only works for listed addresses).
- Make the group and pin the release link.
- Day 7: remind everyone to send the four day-7 items.
