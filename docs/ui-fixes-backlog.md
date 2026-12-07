# UI Fixes & Improvements Backlog (Completed on `main`)

Created: 2026-12-05.
**Status:** All items below (P0, P1, and P2) have been implemented directly on `main` per user request. If `../clutch-ui` (`ui/main`) is used for subsequent UI work, run `make sync-main` there first to pull these changes in.

---

## P0 — Security, Trust & Broken Core Flows

### 1. Card validation UX & SMS-first onboarding (Option 1)
- **Files:** `app/lib/ui/screens/wallet/add_card_screen.dart`, `app/lib/ui/screens/wallet/add_account_sheet.dart`, `app/lib/ui/screens/onboarding/onboarding_screen.dart`, `app/lib/ui/screens/wallet/wallet_screen.dart`
- **Changes:**
  1. In `OnboardingScreen`: put **Connect bank SMS** *before* manual **Add your wallet** so most users pick their real cards straight from SMS auto-detection rather than typing digits by hand.
  2. In `AddCardScreen`:
     - Replace the caption under `Last 4 digits` with an honest privacy explanation: *"Used only to match your bank SMS and label your card. Clutch never asks for your full card number, so it can't verify card numbers on its own."*
     - When `dataSourcesProvider` reports `SmsAccess.granted`, cross-check `(selected.bank, digits)` against `detectedMethodsProvider` (or imported transactions):
       - Match found → show positive hint: *"Matched N {bank} SMS ending ••{digits}"*.
       - No match found → show inline soft-confirmation warning before saving: *"No {bank} SMS found for ••{digits} in the last 180 days. Double-check the digits, or save anyway if this is a new card."*
     - Soft-confirm obviously dummy patterns (`0000`, `1111`…`9999`, `1234`) when unmatched.
     - Surface `StateError` from `saveCard()` (duplicate same-bank `last4`) with a clear inline message instead of the generic `"Could not save this card. Try again."`
  3. In `AddAccountSheet`: enforce `FilteringTextInputFormatter.digitsOnly` + `LengthLimitingTextInputFormatter(4)` on `_accountLast4` and `_debitLast4` and show an error if >4 digits are pasted instead of silently slicing (`_cleanLast4`).
  4. On `WalletScreen` / `CardDetailScreen`: show a quiet status cue when a manually added card hasn't been seen in SMS/statements yet (*"Added manually · connect SMS or import a statement to verify"*).

### 2. PIN safety & PIN management in Settings
- **Files:** `app/lib/ui/screens/onboarding/onboarding_screen.dart`, `app/lib/ui/screens/settings/settings_screen.dart`
- **Changes:**
  1. Onboarding Step 3 PIN setup: add `FilteringTextInputFormatter.digitsOnly` and a mandatory **Confirm PIN** field so one obscured typo cannot lock the user out.
  2. Settings → Privacy & security: add **App PIN** controls (`Set PIN` / `Change PIN` / `Remove PIN` via `hasPin()` and `setPin()`), requiring current PIN or biometric unlock before changing/removing.

### 3. Edit credit card & edit/delete bank accounts
- **Files:** `app/lib/ui/screens/cards/card_detail_screen.dart`, `app/lib/ui/screens/wallet/wallet_screen.dart`, `app/lib/ui/screens/wallet/add_account_sheet.dart`
- **Changes:**
  1. `CardDetailScreen`: add an **Edit card** sheet allowing edits to `last4`, `network`, `billingDay`, `dueDay`, `anniversaryMonth`, `paysInFull`, and **manual `pointsBalance`** (SPEC §3.3).
  2. `WalletScreen`: make `_AccountRow` tappable to open an edit/delete sheet calling `saveAccount()` and `removeAccount()` (with confirmation dialog).

### 4. Date-range end-of-day bug & consistent "Quarter"
- **Files:** `app/lib/ui/screens/spends/transactions_screen.dart`, `app/lib/ui/screens/spends/spends_screen.dart`
- **Changes:**
  1. Add 1 day (`DateTime(end.year, end.month, end.day + 1)`) to `_dateRange.end` / `_customRange.end` when querying `watchTransactions` and `watchSpends`, since `showDateRangePicker` returns midnight (`00:00:00`) and repository queries use half-open `[from, to)`.
  2. Align `SpendsScreen`'s `_SpendsPeriod.quarter` with calendar quarters (matching `InsightsScreen` and `calendarQuarter` in the engine).

---

## P1 — Everyday Usability & Accurate Copy

### 5. Pay, Scan & Store Search flow polish
- **Files:** `app/lib/ui/screens/pay/pay_screen.dart`, `app/lib/ui/screens/scan/scan_screen.dart`, `app/lib/ui/screens/stores/store_search_screen.dart`, `app/lib/main_preview.dart`
- **Changes:**
  1. `PayScreen`: debounce `_loadRecommendation()` by 150 ms while typing in `AmountField` (SPEC §4.1).
  2. `PayScreen`: when `_channel == PayChannel.online`, label the bottom CTA `"I'll pay online (${rec.best.label})"` instead of `"I'll tap my card (...)"`.
  3. `PayScreen`: avoid showing `"Open ${merchant.name}"` for stores Clutch has no link for (add `canOpenStore` contract helper or show a brief snackbar instead of silently hiding the button on tap).
  4. `ScanScreen`: validate scanned QR strings start with `upi://pay` (case-insensitive); reject non-UPI URLs/barcodes with `"That's not a UPI payment QR code."` instead of passing raw URLs to Pay.
  5. `StoreSearchScreen`: when `_autoSelectExact` is set (`?q=Amazon&amount=2500`), match exact store name (`m.name.toLowerCase() == query.toLowerCase()`) before falling back to `items.length == 1`, and pass `?channel=online` in `main_preview.dart` too.

### 6. Transactions & Subscriptions completeness
- **Files:** `app/lib/ui/screens/spends/transactions_screen.dart`, `app/lib/ui/screens/spends/spends_screen.dart`
- **Changes:**
  1. `TransactionsScreen` filters: expose all 16 `SpendCategory` values (e.g. via a "Category" filter chip + bottom sheet) rather than hardcoding 4.
  2. `_AddTransactionSheet`: add date picker, spend/refund direction toggle, decimal rupee input (`double.tryParse` → paise), bank account/UPI/debit picker alongside credit cards, and unique IDs (`microsecondsSinceEpoch` + random).
  3. `_EditTransactionSheet`: allow decimal rupees in Split (so ₹1,000.50 can be split), and add a confirmation dialog before `onDelete()`.
  4. `SpendsScreen`: wire `addSubscription()` ("Add subscription" button) and `removeSubscription()` (dismiss/remove action on each row).

### 7. Misleading sign/status & error handling
- **Files:** `app/lib/ui/screens/alerts/bank_change_screen.dart`, `app/lib/ui/screens/cards/card_detail_screen.dart`, `app/lib/ui/screens/cards/renewal_decision_screen.dart`, `app/lib/ui/screens/settings/settings_screen.dart`
- **Changes:**
  1. `BankChangeScreen`: only show negative red when `impactPaisePerYear > 0` (costs you money); when `impactPaisePerYear < 0`, display positive green (`+₹X a year`, *"Saves you"*). Same clear `"Costs ₹X/yr"` / `"Saves ₹X/yr"` wording on `CardDetailScreen` line 567.
  2. `CardDetailScreen`: hide or disable `"Used it"` when a benefit is locked (`detail.startsWith('Unlocks after')`).
  3. `RenewalDecisionScreen`: render month names (`January`…`December`) instead of `"Renews in month ${card.anniversaryMonth}"`, and pull `cardDetailProvider` to show actual `annualFeePaise` and `feeDueOn`.
  4. `SettingsScreen`:
     - Show loading/progress state + completion snackbar on "Bank SMS import" (instead of silent `drain<void>()`).
     - Catch `StateError` / generic errors in `_showImportStatement` (currently only catches `FormatException`) and show inline error text.
     - Stop hardcoding `'Version 0.1.1'` (line 696); read version from `debugReport` / contract once exposed.

---

## P2 — Design Hygiene & Tests
- Reconcile dark-mode hex values between `design/tokens.json` and `app/lib/ui/theme/tokens.dart`.
- Replace raw `Color(0xFF...)` literals in `card_detail_screen.dart`, `insights_screen.dart`, `savings_share_sheet.dart`, replace `Icons.ios_share_rounded` with `ClutchIcons`, and raise `_MiniCardBadge` font size from `8.5` (or remove text label).
- Fix stale golden test selector in `app/test/ui/pay_screen_test.dart:370` (`find.text('Paid with HDFC Millennia')`) and add widget tests for `AppLockGate`, `ClutchNavBar` confirmation snackbar, `DetectedMethodsSheet`, and `SettingsScreen` backup/PDF/PIN flows.
