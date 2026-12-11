# Clutch: session handoff (read this first in a new terminal)

Last updated: 2026-12-09. Covers the build from the first beta to 0.2.0, the feed and audit run-2.
The source of truth stays `docs/SPEC.md` (what to build) and `AGENTS.md` (who owns what). This file is
the "where are we and how do things actually work" layer on top.

**What to build next: `docs/todo.md`. Tick and update it in the same session as the work.**

**Strategy, decisions, gaps and tests: `docs/tracker.md`. Read it for any business, product or marketing question, and update it in the
same session whenever something is decided, researched, tested or disproved.**

## 1. State right now

- **Latest app: v0.2.0** (versionCode 2015 arm64 / 1015 armv7), published 2026-12-09 on https://github.com/Asha0509/clutch-releases/releases (signed `CN=Clutch, O=Clutch, C=IN`).
- Catalogue: 71 card records (70 cards; Axis Atlas has a second dated version from 1 July 2027), 28 offers, **29 feed updates** (approved 12-09,
  except the 2 Atlas items added after). Phones on 0.2.0 read `catalogue.signed.json`; sign after each publish (§4d).
- Security: audit run-2 done (`~/security-audit-skill/clutch/run-2/REPORT.md`), fixes and issue #35 merged.
- Next: testers on 0.2.0, the one-page report (issue #36) for 0.2.1, Gmail for 0.3.0 (`docs/gmail-plan.md`).

## 2. Release history (all on 2026-12-03)

| Version | What shipped |
|---|---|
| 0.1.0 | First beta APK |
| 0.1.1 | Fixes from first review; UI tasks of contract v1.1 (issue #9) |
| 0.1.2 | "Other card" for cards not in the catalogue, backup v2 (all tables), weekly note + monthly backup reminder, debug report + redacted error log, PIN lockout (5 tries then 30 s doubling to 1 h), one pilot "check" per payment, `rulesKnown`, launcher icon + splash assets (issue #14) |
| 0.1.3 | "Paid with … saved" shown by the background job (+2/+5 min SMS re-checks after Pay), card conditions (ICICI Amazon Pay Prime switch, issue #15), payment-count milestones (Amex "4 × ₹1,500"), `surcharges[].strictly_above`, catalogue loader skips records an old app can't read |
| 0.1.4 | Antigravity's polish: launch splash with tagline, light default + Appearance setting, 3-frame onboarding, redesigned screens, savings count-up + share card, pull-to-refresh. Contract: `themeMode()/setThemeMode()` |
| 0.1.5 | Theme choice persisted (issue #16) |
| 0.1.6 (12-07) | 2026-12-05 backlog (UI + engine/data), full/lite flavors, security: private notifications, 8-char backup passphrase, bank-name-only SMS senders, delete-all clears error log; faster adoptDetected. SPEC §8.1 threat model |
| 0.1.7 (12-07) | Accuracy screen: predicted vs statement points (Insights, card detail); older statement imports no longer overwrite newer card data |
| 0.2.1 (12-09) | Team-test fixes: SMS import on fresh installs, negative spends / bill payments, card removal cleanup, statement diagnostics; Gmail import; Your Clutch report; screens #36-#43. Schema v12 |
| 0.2.2 (12-10) | Payment questions ("Check these payments", answers remembered per payee, refunds linked to purchases), bank-account statement PDFs, import feedback, PIN dots (#44-#46). Schema v13 |
| 0.2.3 (12-11) | Card limit alert + credit limit field (#47), Kotak card statements, Scapia cards, 10 milestone values (catalogue 2026.12.11-1) |
| 0.2.4 (12-11) | Background SMS/Gmail reading, Gmail statements, small-payments notice, savings coach, points expiry, screenshots on by default (#48-#50); release page is the tester guide |

## 3. Repos and layout

- `clutch/` (this repo, branch `main`): app + packages. Claude Code owns `packages/**`, `app/lib/data/**`,
  `app/lib/app/**`, `app/lib/main.dart`, `app/android/**` (except widget layouts), `pipeline/**`,
  `categoriser/**`, `Makefile`, `docs/**`.
- `../clutch-ui` (git worktree, branch `ui/main`): Antigravity's UI. Never edit `app/lib/ui/**`,
  `app/assets/**`, `main_preview.dart`, `design/**`. Need UI work → `gh issue create --label ui`.
- `../clutch-data` (public repo): catalogue source (`catalogue/cards/*.json`, `catalogue/offers/*.json`,
  `merchants.json`), `schema/` (copy of the engine's), `snapshots/` (crawled source text), `crawler/`,
  `tools/` (`build_catalogue.py`, `validate_numbers.py`, `import_manual.py`), `catalogue/GAPS.md`.
  GitHub Actions crawls daily and publishes `catalogue.json`; phones fetch it every 6 h and on open.
- `Asha0509/clutch-releases` (public): APK releases + the in-app update feed.

Key code:
- Contract: `packages/clutch_contract/lib/src/` (`models.dart`, `catalogue.dart`, `ledger.dart`,
  `repository.dart`, fakes in `fake_repository.dart` / `fake_ledger.dart`).
  `FakeLedger` is a mixin that does NOT implement `ClutchRepository`: new repository methods go in
  `FakeClutchRepository`, or `@override` fails analysis.
- Engine (pure Dart): `packages/clutch_engine/lib/src/` (`score.dart`, `tracker.dart`, `alerts.dart`,
  `changes.dart`, `recommend.dart`, `recurring.dart`, `sms.dart`, `upi.dart`). Golden tests in
  `test/golden/`, one file per behaviour. Schema: `packages/clutch_engine/schema/catalogue.schema.json`
  (copy to clutch-data `schema/` after changes).
- Data: `app/lib/data/` (`real_repository.dart`, `real_ledger.dart`, `db.dart` = drift **schema v11**,
  `platform/` = background, notifications, sms, upi_handoff, widget_data, error_log, app_lock).
  Settings live in the `settings` key/value table (e.g. `theme_mode`, `last_backup_at`, `pin_fails`).

## 4. How to do things (the commands that actually work here)

**Work in Ubuntu: `~/code/clutch` and `~/code/clutch-data` (since 2026-12-08).** Ubuntu's disk is on D: (`D:\WSL\Ubuntu`).
The Windows folder `C:\Users\ashaj\code\clutch` is now only for release builds. Don't edit or delete it: `clutch-ui` is a git
worktree of it, and it holds `key.properties`. Antigravity stays in `C:\Users\ashaj\code\clutch-ui`.

- **Check:** `make check`. `make sync-ui` = merge `origin/ui/main` + check. If `pub get` hangs on the network, run the same
  steps with `flutter pub get --offline` and `flutter analyze --no-pub` / `flutter test --no-pub`.
- **Drift codegen** after `db.dart` changes: `cd app && dart run build_runner build --delete-conflicting-outputs`.
- **Release** (no PRs; push straight to main after the check passes):
  1. Bump `version:` in `app/pubspec.yaml` (`0.1.N+M`; versionCode becomes 2000+M), commit, push.
  2. In the Windows folder (`/mnt/c/users/ashaj/code/clutch`), `git pull --ff-only` first. Build on Windows Flutter: temporarily set `flutter.sdk=C:\\dev\\flutter` in `app/android/local.properties`
     (back it up first), run
     `cmd.exe /c "cd /d C:\users\ashaj\code\clutch\app && C:\dev\flutter\bin\flutter.bat build apk --release --flavor full --split-per-abi"`,
     then restore `local.properties` and run `flutter pub get` on Linux (otherwise package resolution breaks).
  3. Verify: `D:\Android\Sdk\build-tools\36.0.0\apksigner.bat verify --print-certs <apk>` (expect `CN=Clutch`)
     and `aapt2.exe dump badging <apk>` (versionName/versionCode).
  4. Publish: `gh release create vX --draft`, upload each APK with `timeout 300 gh release upload … --clobber`
     in a retry loop, and only after **both** assets show the exact local byte size run
     `gh release edit vX --draft=false --latest --target main`. GitHub uploads stall often (each APK took 1–4 tries).
- **Keystore:** kept offline, `key.properties` is gitignored. Never commit either.
- **Catalogue change** (in `../clutch-data`):
  1. Edit JSON (keep existing formatting: cards/offers `indent=2`, `merchants.json` and `snapshots/state.json` `indent=1`).
  2. `uv run python crawler/crawl.py --hosts <host>` to snapshot new source URLs (crawlable hosts only).
  3. `python tools/build_catalogue.py` then `python tools/validate_numbers.py` (now checks every record when
     given no files; **before 2026-12-04 the no-arg form silently checked nothing**). The only known failure is
     `yes-kiwi` (its PDFs were never captured).
  4. Commit, `git pull --rebase` (the daily crawl bot pushes often; on conflicts in `snapshots/state.json`
     take origin's and add your new keys), push. CI `validate` + `publish` run on push.
  - For the engine to read a new field, ship the app first; an old app may choke on new fields
    (0.1.3+ skips unreadable records; 0.1.2 and older crash).

## 4b. Play Protect and the Lite build (2026-12-07)

- Most of the team couldn't install: Play Protect's India "enhanced fraud protection" blocks sideloaded APKs
  that declare `READ_SMS`/`RECEIVE_SMS` or an Accessibility service (Clutch has both). Not a bug in the app.
- Fix: two Android flavors in `app/android/app/build.gradle.kts`: **full** (everything) and **lite**
  (`src/lite/AndroidManifest.xml` removes both SMS permissions and `CheckoutHelperService`). Same
  applicationId, so Full can be installed over Lite keeping data.
- `MainActivity.smsDeclared()`: in Lite, SMS status/request return "denied" (never "restricted").
- Contract: `isLiteBuild()` (Real: `appFlavor == 'lite'`, Fake: false). UI hides SMS steps/checkout helper (issue).
- Builds now need `--flavor full|lite` (Makefile `run`, `demo`, `demo-apk` updated). Release APKs land as
  `app-<abi>-full-release.apk` / `app-<abi>-lite-release.apk`; publish them as `clutch-<ver>-arm64.apk` and
  `clutch-<ver>-lite-arm64.apk`. Team instructions: `docs/install.md`.
- 2026-12-05: a big UI/data backlog (`docs/ui-fixes-backlog.md`) was done uncommitted directly on main. Checked
  2026-12-07: engine/contract/data changes are sound; UI had a compile error (`card_detail_screen.dart:273`
  `const Divider(color: heroBorder…)`) and one failing test, sent to Antigravity.

## 4c. "Spent so far" (2026-12-08, on main, not released)

- `setSpentSoFar(cardId, period, paise)` / `spendPeriods(cardId)`. The figure replaces Clutch's total up to that moment; later payments add
  (`targetSpend` in `score.dart`), so old SMS or statements imported afterwards never count twice. It lapses with its period.
- Stored in its own table (`spend_starts`, schema v10), not on `UserCard`: the UI rebuilds cards field by field and would wipe it.
- Covers spend milestones and fee waivers. Not reward caps, and not payment-count milestones.
- `flutter pub get` can hang on the network: use `--offline` (packages are cached).

## 4d. Towards 0.2.0 (2026-12-08, on main, not released)

- One release at the end, **0.2.0**. Engine, data and contract are done for: feed (`feed.dart`), spending split (`spending.dart`), EMIs, tags, several PDFs,
  new cards (`new_cards.dart`), login and usage (`app/lib/data/usage.dart`). Screens are issues #25, #26, #28, #29 (#27 login is on hold). What is left: `docs/todo.md`.
- Database is now **schema v11** (`payments.tag`).
- **Login and usage are on hold and off** (no `CLUTCH_SERVER` in the build). Supabase before about 25 outside users; `server/` (PocketBase) is only a reference for its tables and rules.
- The login is not in backups. Delete-all keeps only the phone's key until the server copy is deleted.
- **Card data is signed (0.2.0+).** Phones read `catalogue.signed.json`. After CI has published `catalogue.json`: `git pull`, then
  in **this** repo `uv run --script pipeline/sign_catalogue.py` (lists old and new values and a code), and after the founder approves `--approve <code>`, commit and push `clutch-data`. The tool
  never runs code from `clutch-data`. The key is `~/.clutch/catalogue.key`, outside
  every repo: never commit, print or send it. 0.1.7 and older still read the unsigned `catalogue.json`, so a push to `catalogue/**` reaches them at once.
- Feed news goes in `clutch-data/catalogue/updates.json`, only after the founder approves.
- **Clutch Demo**: `--flavor demo -t lib/main_demo.dart`. Own app id (`.demo`), sample wallet in memory, no SMS. Safe beside the real app.
- Test builds: the release steps above plus `--build-name 0.2.0-testN --build-number N` (test5 used 13), never published. The real 0.2.0 needs a higher number.

## 5. Rules we settled on (beyond AGENTS.md)

- Facts only from the bank's own page/PDF, every number with `source.url` + `verified_at`; can't verify → leave
  out and note in `catalogue/GAPS.md`. Never guess. Offers whose value depends on product or tier
  (Apple "up to ₹15,000", CKC, Goibibo per booking type) are skipped, not approximated.
- Never send card numbers, last 4 digits or holder names to any external service.
- Bank sites: use the user's own Chrome (Claude in Chrome) at a human pace; don't bypass bot protection,
  don't sign in (OTP/login walls = stop), don't accept site terms, ask before downloading files.
- Records/Obsidian: light version (one record per phase, not per commit).
- After every Antigravity push: review that it touches only UI files, imports no platform plugins, and computes
  no money; then `make sync-ui`.

## 6. Open items (nothing blocking)

**Funding gaps, stress test and the proposed order (not yet agreed):** `docs/funding-readiness.md` (Part B overrides Part A). Known engine
weakness: one-payment-at-a-time scoring can lose to a fixed card-per-shop note (33 of 120 simulated cases; four simple fixes tried and rejected, see B1b).

0. **Next security work (not yet approved):** signed `catalogue.json` (SPEC §8.1, highest value), hide widget
   amounts under app lock, 6-digit PIN, "report wrong suggestion", Play Store listing after the beta
   (`docs/strategy.md` §1, `docs/beta-test-plan.md` §5).
   **Accuracy (SPEC §6.11):** engine, contract, data and debug report are on main; the screen shipped in 0.1.7 (issue #20).
   Needs two imported PDFs per points card; ≤0.1.6 never saved the balance per statement, so those need re-importing.
   The PDF points regex ("… Closing Balance N") is only tested on constructed text: expect per-bank fixes.

1. **Amex MRCC "4 payments of ₹1,500+ → 1,000 points" catalogue entry**: ready (engine supports it since 0.1.3).
   Publish only once nobody is on 0.1.2. Entry and source are in `docs/gaps-and-next-steps.md` §1.3.
2. **Offers**: HDFC (SmartBuy needs OTP sign-in), IDFC credit (poshvine site doesn't load), YES (PDF T&Cs, mostly
   November-only), AU not started. Details in `clutch-data/catalogue/GAPS.md` "Offers round 2".
3. **YES Kiwi**: capture its 3 PDFs (KFS, MITC, Klick guide) so `validate_numbers.py` can check it.
4. **Blocked on people** (`docs/gaps-and-next-steps.md` §3): Axis Flipkart quarter start, Axis Ace via Google Pay,
   AU/Novio drafts, IDBI point value, SMS templates for several banks (need redacted real SMS), and everything only a
   real phone shows (SMS permission + restricted settings, UPI apps, checkout helper).
5. Small: onboarding sample suggestion counts as one pilot "check" (deliberately left).

## 7. Next session: start here

1. Read `AGENTS.md`, `docs/SPEC.md`, this file, then `docs/gaps-and-next-steps.md`.
2. `git fetch` in `clutch/` and `clutch-data/`; check `git log main..origin/ui/main` and `gh issue list`.
3. Collect the team's review notes and turn them into fixes (engine/data here, UI → `ui` issues).
4. Ask whether everyone is on ≥0.1.3; if yes, publish the Amex count milestone (open item 1).
