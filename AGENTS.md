# Clutch: shared rules for every agent

Clutch is an Android app (Flutter) that tells an Indian credit-card holder, before they pay, which of
their own cards or payment methods saves the most, and why. It also watches for "slow leaks":
renewal fees, milestones, expiring points, and bank rule changes priced in rupees for the user.

Two agents build it in parallel. Both read this file.

**Product scope: `docs/SPEC.md` is the source of truth** (it replaces the MVP scope in `docs/PLAN.md`). Both agents build what it describes, in its §10 order; PLAN.md still holds the scoring formula and data-pipeline detail.

| Agent | Works in | Branch | Owns |
|---|---|---|---|
| **Antigravity** (UI) | `../clutch-ui` (git worktree) | `ui/main` | `app/lib/ui/**`, `app/assets/**`, `app/lib/main_preview.dart`, `app/android/app/src/main/res/layout/**` + widget layouts, `design/**` |
| **Claude Code** (engine, data, integration) | `clutch/` | `main` | `packages/**`, `app/lib/data/**`, `app/lib/app/**`, `app/lib/main.dart`, `app/android/**` (except widget layouts), `pipeline/**`, `categoriser/**`, `Makefile`, `docs/**` |

**Never edit a file you don't own.** Need something from the other side? Open a GitHub issue:
`gh issue create --label <ui|contract|engine> --title "..." --body "..."`, and leave a `// TODO(issue #N)` at the spot.

## Architecture (do not change without a `contract` issue)

```
app/lib/ui/        screens + widgets + theme. Talks ONLY to ClutchRepository (via Riverpod providers).
app/lib/app/       router (go_router), providers, bootstrap. Chooses Fake vs Real repository.
app/lib/data/      RealClutchRepository: drift DB, engine calls, platform services (UPI intent,
                   notifications, home widget data, WorkManager).
packages/clutch_contract/   models + ClutchRepository interface + FakeClutchRepository + money formatting.
packages/clutch_engine/     pure Dart recommender + tracker. No Flutter, no I/O. Fully unit-tested.
pipeline/          Python: crawl bank pages, extract with a local LLM, validate, publish catalogue.json.
categoriser/       merchant-name → category model (scikit-learn, exported as JSON weights).
```

Hard rules:

1. **Money is `int` paise everywhere.** Never `double`. Format only with `formatRupees()` from the contract
   (Indian grouping: ₹1,24,999).
2. **UI never imports platform plugins** (scanner excepted, via a wrapper widget). This keeps the UI
   runnable on Chrome against fake data for fast visual checks.
3. **The UI never computes money.** Every rupee shown comes from the repository.
4. **No invented facts.** Card rules and offers come only from `catalogue.json`, and each record has a source URL.
5. Clutch never moves money, never stores full card numbers, CVV, PIN or bank logins.
6. Android first. The web target exists only for `make preview` (fake data, no plugins). `minSdk` stays at the Flutter default unless a plugin needs more.

## Git workflow

- Small commits, present tense, scoped: `ui(home): ...`, `engine(rewards): ...`, `data(db): ...`.
- Antigravity: commit + `git push origin ui/main` after each screen. Run `make sync-main` before starting a new screen.
- Claude Code: integrate with `make sync-ui` (merges `origin/ui/main` into `main`, runs `make check`), then push `main`.
- `make check` must pass before any push: format, analyze, all tests.

## Commands

- `make check`: format check + analyze + tests (packages and app)
- `make preview`: UI on Chrome with fake data (`app/lib/main_preview.dart`)
- `make run`: app on a connected Android device/emulator
- `make sync-ui` (Claude Code) / `make sync-main` (Antigravity)
