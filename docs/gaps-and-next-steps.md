# Clutch: gaps and next steps

Written 2026-12-03, after v0.1.2. **Status updated for v0.1.3** (✅ = done). Ranked by impact. "UI" means Antigravity needs to do something;
the rest is engine/data work (Claude Code). Times are estimates and include one `make check` (~13 min).

## 1. Worth doing

### 1.1 ✅ "Paid with … · ₹X saved" when Clutch was closed
- **What's wrong:** the bank SMS is caught instantly only while Clutch is still running in the background.
  If Android has closed it, the background job records the payment but the confirmation is never shown
  (it goes to a stream only the open app listens to). Payment checks only run at Pay + 11 min.
- **How:**
  1. `runBackgroundTask` listens to `repo.watchConfirmations()` while it runs and shows each as a notification.
  2. After Pay, schedule extra one-off checks at +2 and +5 min, as well as the existing 11-min "Did you pay?".
- **Why:** the "after you pay" half of the product (SPEC §1.2, §4.1). Without it Clutch looks like it
  missed the payment.
- **UI:** none. **Time:** ~45 min. Can only be fully proven on a real phone.

### 1.2 ✅ Card rules that depend on a membership (ICICI Amazon Pay: Prime vs non-Prime)
- **Done:** engine, contract and catalogue (ICICI Amazon Pay: Prime 5%, non-Prime 3%, from ICICI's card page); Antigravity's switches (#15).
- **What's wrong:** Clutch uses the Prime rates, so a non-Prime holder sees 5% at Amazon instead of 3%,
  and can get the wrong card suggested.
- **How:**
  - Catalogue: an earn rule can say `match.requires: "amazon_prime"`. Each card lists its conditions with a label.
  - Contract (additive):
    - `CatalogueCardSummary.conditions` (id, label);
    - `UserCard.conditionsOff` (set of ids; empty = all on = today's behaviour);
    - `conditionsFor(catalogueCardId)` for the edit screen.
  - Engine: skip a rule whose condition the user switched off.
- **Why:** a wrong suggestion at Amazon, the single biggest merchant, costs the user money and trust.
- **UI:** a switch per condition when adding or editing the card ("I'm an Amazon Prime member").
- **Time:** ~1.5 h + UI.

### 1.3 ✅ (engine) Amex MRCC monthly bonus (1,000 points for 4 payments of ₹1,500+ in a calendar month)
- **Done:** engine and UI support count milestones.
- **⚠️ Still to do:** publish the MRCC catalogue entry **after the team is on 0.1.3**. 0.1.2's parser crashes on a milestone without `spend_inr`; 0.1.3 skips unreadable records instead. The entry is ready:
  `{"id":"four-txns","payments":{"count":4,"min_txn_inr":1500},"period":"calendar_month","value_inr":null,"label":"1,000 bonus points for 4 payments of ₹1,500+ in a month"}`, source: Amex's MRCC page.
- **Note:** the reward is in points, so `value_inr` stays null. It shows as progress on the card but doesn't affect suggestions until a ₹ value is agreed.
- **What's wrong:** not counted, so Amex is under-suggested for ₹1,500+ payments.
- **How:** a count-based milestone in the schema (`count`, `min_txn_inr`, `period`). The engine counts
  qualifying payments, values the bonus like a spend milestone (full value if this payment completes it,
  pro-rata × pace otherwise), and Card detail shows it as a milestone ("2 of 4 payments").
- **Why:** correct ranking for a common team card; uses existing milestone screens.
- **UI:** none (shows through existing milestones). **Time:** ~2 h.

### 1.4 More offers and bank tie-ups in the catalogue
- **What's wrong:** only 22 offers, so Insights' "discounts for your cards" is thin.
- **How:** capture each bank's offers page through Claude in Chrome (the user's own browser, at a human pace),
  `import_manual.py`, `validate_numbers.py`, publish. Every offer needs a source URL and an end date.
- **Why:** offers are often worth more than rewards (10% off vs 1–5% back).
- **UI:** none. **Time:** ~1–2 h per bank. **Needs:** the user's browser to be free.

## 2. Small fixes

| Gap | How | UI | Time |
|---|---|---|---|
| ✅ Cards list can't tell "Other card" from a known card without string-matching `unlisted:` (done via `CardDetail.rulesKnown`) | `UserCard.rulesKnown`, set when listing cards | swap `startsWith('unlisted:')` in `wallet_screen.dart` and `card_detail_screen.dart` | 20 min |
| ✅ PIN lockout countdown (issue #14 part 1, shipped in 0.1.2) | `pinRetryIn()` already on main | show "Try again in 0:30", disable digits | UI only |
| ✅ SBI fees "above ₹1,000" applied at exactly ₹1,000 (17 surcharges flagged where the bank's text says exceeding/more than) | `surcharges[].strictly_above` flag | none | 30 min |
| ✅ HDFC Millennia 5% on Uber, only rides (MCC 4121): already modelled with `require_all` | `match.merchants` + `match.mccs` both required when both given | none | 45 min |
| ⏸ Onboarding sample suggestion counts as one pilot "check" | Left as is: since 0.1.2 it's exactly one check, once, in week 1. A fix needs a contract flag on `recommend` | if pilot numbers ever look off: `recommend(p, log: false)` | 15 min |

**Also in 0.1.3:** the catalogue loader skips a record an older app can't read instead of failing the whole catalogue, so future catalogue fields can't break installed apps.

## 3. Blocked (not a time question)

| Gap | Blocked on |
|---|---|
| Axis Flipkart caps per "statement quarter" | Axis doesn't define where the quarter starts. Ask Axis or read a real statement. |
| Axis Ace 5% on bills paid via Google Pay | Clutch can't see which app pays a bill. Needs a product decision (ask "paying through Google Pay?"). |
| 18 AU cards and YES Novio are drafts | Banks don't publish base earn rates / coin values. |
| IDBI point value ("0.25 paisa" in the FAQ) | The IDBI holder's statement or app. |
| SMS templates for IDBI, IndusInd, Standard Chartered, SBI, HDFC, Axis | Real redacted SMS samples from the team. |
| Anything only a real phone shows (SMS permission, restricted settings, UPI apps, checkout helper) | A teammate installing the APK. |

## 4. Not worth doing yet
- Location-based "best card here": privacy cost, little gain.
- Gmail statement import: only if SMS + PDF statements prove patchy (SPEC §10.5).
