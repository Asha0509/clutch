# Antigravity tasks: contract v1.1

**For:** Antigravity (UI), on `ui/main` in `../clutch-ui`.
**First:** `make sync-main`, so you have contract v1.1 and `FakeClutchRepository` data for everything below.

## Rules (from AGENTS.md)
- Edit only `app/lib/ui/**`, `app/assets/**`, `app/lib/main_preview.dart`, `design/**`.
- Talk only to `ClutchRepository` through providers in `app/lib/ui/providers.dart`.
- Never compute money: every ₹ comes from the repository. Format with `formatRupees()`.
- No platform plugins in the UI.
- Check every screen with `make preview` against the fake, in light and dark mode.
- After each task: `make check`, commit `ui(<area>): ...`, then `git push origin ui/main`.
- If something is missing from the contract: open `gh issue create --label contract`, leave `// TODO(issue #N)` at that spot, and move on.

Contract file: `packages/clutch_contract/lib/src/ledger.dart` (bottom section "Contract v1.1") and `repository.dart`.

---

## Task 1: Pay goes through `startPayment` (payment confirmation)
**File:** `screens/pay/pay_screen.dart`

The bank SMS now confirms payments automatically. The Pay screen has to tell the repository a payment has started.

1. In `_openUpiApp()`, call this before `repo.openPayApp(...)`:
   ```dart
   await repo.startPayment(purchase, suggestedMethodId: rec.best.methodId);
   ```
   Use the purchase from `_currentPurchase()`.
2. "I'll tap my card" (or however the card-tap path is labelled) does the same `startPayment` call. Then show "We'll confirm when your bank's SMS arrives" and go back to Home.
3. Keep the confirm sheet (`confirmPayment`) as a **fallback** link: "Already paid? Record it now". It must not be the main step any more. Once `startPayment` has run, don't also call `confirmPayment` for the same payment, or the payment would be counted twice.

**Done when:** in preview, Pay → UPI app → back to Home works, and nothing asks "which card did you use?" right after Pay.

## Task 2: "Paid with X · +₹Y saved"
**Files:** `providers.dart`, plus app-level UI (for example the shell that holds the nav bar)

1. Add a provider: `final confirmationsProvider = StreamProvider((ref) => ref.watch(clutchRepositoryProvider).watchConfirmations());`
2. Listen app-wide, with `ref.listen` in the top-level scaffold. On each `PaymentConfirmation`, show a snackbar or toast for about 4 s:
   - `followedSuggestion == true`: **"Paid with {methodLabel} · +{formatRupees(savedPaise)} saved"**. If `savedPaise` is 0, show just "Paid with {methodLabel}".
   - `followedSuggestion == false`: **"Paid with {methodLabel}"** and a muted second line, "Next time: try the suggested card".
   - Tapping it opens Transactions (`Routes.transactions`).
3. The fake emits one confirmation 3 s after you subscribe, so you can see it in preview.

## Task 3: "Did you pay?" sheet (check it against the new data)
**File:** `screens/home/home_screen.dart` (this already exists)

Use `FakeClutchRepository(withPendingPayment: true)` in `main_preview.dart`. The fake then returns one pending payment (Swiggy ₹560, 14 min ago). Check the sheet against it:

- **Fix first:** Home's Did-you-pay card puts a `ListTile` inside a `DecoratedBox` with a background colour. Flutter asserts on this ("ListTile background color or ink splashes may be invisible"), so `home_scan_stores_test.dart` fails as soon as there's a pending payment. Wrap the `ListTile` in its own `Material` (with the colour and shape on the `Material`). Then add a widget test using `FakeClutchRepository(withPendingPayment: true)`.
- Title: "Did you pay {merchant} {formatRupees(amount)}?"
- Buttons:
  - **Yes**: `resolvePendingPayment(id, paid: true)`.
  - **Yes, with another card**: a method picker (cards and accounts from the wallet), then `resolvePendingPayment(id, paid: true, methodId: picked)`.
  - **No**: `resolvePendingPayment(id, paid: false)`.
- The sheet opens by itself when `watchPendingPayments()` has items and the app is on Home. Show at most one sheet at a time. Use a Home card as a fallback if the sheet was dismissed.

## Task 4: Cards found in your SMS
**Files:** `screens/onboarding/onboarding_screen.dart`, `screens/wallet/wallet_screen.dart` (the Cards tab), `providers.dart`

Data: `watchDetectedMethods()` returns `List<DetectedMethod>` with:
- `bank`, `last4`, `kind` (card / account);
- `transactionCount`, `spendPaise`, `lastSeen`;
- `catalogueMatches` (that bank's cards in the catalogue).

The fake returns an HDFC card ••5521 with 2 catalogue matches, and a Kotak account ••0042.

1. **Onboarding**, right after the SMS import finishes: a step **"We found these in your SMS"**.
   - One row per item: "{bank} card ••{last4} · {transactionCount} payments · {formatRupees(spendPaise)}".
   - **Add** on a card row opens the existing Add card flow, with the bank pre-selected and `last4` pre-filled. Offer `catalogueMatches` as the variant choices ("Which HDFC card is this?"), with "Not listed" as the last option.
   - **Add** on an account row opens the add-account sheet with `accountLast4` pre-filled. For a debit card, pre-fill `debitLast4`.
   - **Not mine** calls `dismissDetectedMethod(id)`.
   - "Skip" moves on.
2. **Cards tab:** while the list isn't empty, show a banner at the top, **"Found {n} more in your SMS"**, that opens the same list.
3. You don't need to move transactions after the user adds a card. Saving a card or account with that last 4 does it in the repository.

## Task 5: Money left on the table
**Files:** `screens/insights/insights_screen.dart` plus a new `screens/insights/missed_savings_screen.dart`; Home gets a card; `providers.dart`

Data: `watchMissedSavings(from, to)` returns `MissedSavingsReport` with:
- `earnedPaise`, `bestPaise`, `missedPaise`, `transactionsChecked`;
- `items` (biggest miss first), each with `transaction`, `usedMethodLabel`, `bestMethodLabel`, `earnedPaise`, `bestPaise`, `missedPaise` and `reason`;
- `byBestMethod` (label → ₹ missed).

1. A provider keyed by period (default: last calendar month).
2. **Insights**: a top card, **"Last month you left {formatRupees(missedPaise)} on the table"**, with the line "You earned {earned} · best possible {best} · {transactionsChecked} payments checked". Tapping it opens the full screen.
3. **Full screen:**
   - **Period switch**: this month, last month, last 3 months.
   - **Summary**: earned vs best possible, as one simple horizontal bar.
   - **"Use these more"**: one row per `byBestMethod` entry, e.g. "Axis Ace · {₹} more".
   - **List**: one row per item, "{merchant} · {formatRupees(transaction.amountPaise)} · {date}". Under it: "Paid with {usedMethodLabel} → {bestMethodLabel} would give {formatRupees(missedPaise)} more ({reason})".
   - **Empty state**: "You picked the best card every time", with a check icon.
   - **Share**: a "Share" button that copies a short text summary. A UI-side text share is fine; do not add a share plugin to the UI.
4. **Home**: show a small card under "Saved this month" only when `missedPaise ≥ ₹100`.
5. Label the screen as an estimate: "Estimated with today's caps and offers".

## Task 6: Transactions show the method label
**File:** `screens/spends/transactions_screen.dart` (around line 226)

Use `tx.methodLabel ?? cardNames[tx.methodId] ?? tx.methodId`. The repository now fills `methodLabel` on every transaction, for example "HDFC Bank card ••5521 (not added)" for cards seen only in SMS. A label ending "(not added)" gets a small "Add card" chip that opens the Task 4 flow for that item.

## Task 7: Update banner
**Files:** Home or Settings; `providers.dart` already has the `checkForUpdate` provider

When it returns an `UpdateInfo`, show a slim banner, "Clutch {version} is available", with an **Update** button that calls `openUpdate(info)`. Show `notes` in a bottom sheet if the user taps the banner body.

## Task 8: Checkout helper (Settings, behind a flag)
**File:** `screens/settings/settings_screen.dart`

Data: `watchCheckoutHelper()` returns `CheckoutHelperStatus`:
- `available`: if false, hide the whole section. The real app returns true on Android (false on web/tests); the fake returns true.
- `serviceOn`;
- `apps` (`packageName`, `label`, `enabled`).

1. A section titled **"Checkout helper"** with this explainer: "Shows your best card on the payment page of these apps. Reads only the amount and store on that page; nothing is stored."
2. If `!serviceOn`, a button **"Turn on in Android settings"** calls `openAccessibilitySettings()`. Add a 2-step illustrated hint: "Installed apps → Clutch → On". On Android 13+ sideloaded installs this also needs "Allow restricted settings", so reuse the SMS walkthrough component.
3. One switch per app → `setCheckoutApp(packageName, value)`.

## Task 9: Shop online can start with a store and amount
**File:** `screens/stores/store_search_screen.dart`, plus `screens/pay/pay_screen.dart` if needed

The Quick Settings tile and "Share → Clutch" open the app at `/stores?q=<store>&amount=<rupees>` (both optional).
- Read them with `GoRouterState.of(context).uri.queryParameters`.
- Pre-fill the search with `q`. If exactly one store matches, go straight to Pay with `amount` filled in.
- I wire the route and the Android side. You only read the parameters.

## Task 10: Small fixes
- Card detail → benefits: a "Used it" button per counted benefit (`entitlementCount != null`) → `logBenefitUse(id)`. Show "{remaining} left · resets {date}".
- Benefits with a `detail` starting "Unlocks after" show a lock icon and that text.

## Task 11: Shared statement PDF opens the import
**File:** `screens/settings/settings_screen.dart`

"Share → Clutch" on a statement PDF opens `/settings?statement=shared`. When that query parameter is present, open the existing statement-import sheet straight away (card picker + password field). Its import button calls `pickAndImportStatement(...)` as today; the repository uses the shared file instead of the picker.

## Task 12: Pick the debit card when adding an account
**Files:** the add-account sheet (onboarding and Settings → Cards & accounts), card detail for accounts if you show one

Data: `debitCardsFor(bank)` returns that bank's debit cards from the catalogue (`CatalogueCardSummary`). `BankAccount.debitCatalogueId` stores the choice. The fake returns one for ICICI ("Platinum Debit Card").

1. When "Has a debit card" is on and `debitCardsFor(bank)` isn't empty, show **"Which debit card?"** with those options, plus "Not listed" (which leaves `debitCatalogueId` null).
2. Save with `saveAccount(account with debitCatalogueId: picked.id)`.
3. In the Cards tab, debit cards show their name ("ICICI Bank Platinum Debit Card ••1234") when `debitCatalogueId` is set.
4. Don't show debit cards in Add card search: `searchCatalogue` now returns credit cards only.

---

## Done checklist (for the PR description)
- [ ] 1 startPayment in Pay
- [ ] 2 confirmation toast
- [ ] 3 Did-you-pay sheet against the fake
- [ ] 4 found-in-SMS (onboarding + Cards banner)
- [ ] 5 money left on the table (Insights, screen, Home card)
- [ ] 6 transaction method labels
- [ ] 7 update banner
- [ ] 8 checkout helper settings
- [ ] 9 store/amount query params
- [ ] 10 benefit "Used it" and unlock hint
- [ ] 11 shared PDF opens the statement import
- [ ] 12 debit card picker on add account
- [ ] `make check` green, pushed to `ui/main`
