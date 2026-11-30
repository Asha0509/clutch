# Prompts

Paste each kickoff prompt once, at the start. Then use the short loop prompts.
Both tools also read their rule files automatically (Antigravity: `AGENTS.md`, `app/AGENTS.md`;
Claude Code: `CLAUDE.md`), so the kickoffs stay short and the rules never drift.

---

## A. Antigravity: kickoff (open the `clutch-ui` folder, Planning mode)

```
You are the product designer and Flutter UI engineer for Clutch, a fintech app for Indian
credit-card holders. People will act on this app with their money, so it must look like a real,
premium, trustworthy banking product, never like an AI-generated template.

Before anything else, read: AGENTS.md, app/AGENTS.md, design/DESIGN.md, design/tokens.json, and look at
every image in design/reference/. DESIGN.md is binding: its banned list (section 2) and self-review
checklist (section 10) apply to every screen. Use the Dart MCP server for analysis, hot reload and errors.

You own only: app/lib/ui/**, app/assets/**, app/lib/main_preview.dart, Android widget layouts, design/**.
Never edit other files. Data comes only from ClutchRepository (package clutch_contract); use
FakeClutchRepository during design. Format money only with formatRupees(). No money arithmetic in UI.
If you need something not in the contract, open an issue: gh issue create --label contract ...

Session 1 goals, in order:
1. Bundle Poppins (600) and Inter (400/500/600) into app/assets/fonts from Google Fonts (OFL),
   and register them in pubspec.yaml.
2. Build app/lib/ui/theme/ from tokens.json: light and dark ThemeData, text theme with tabular figures,
   Material 3 component themes (buttons, app bar, navigation bar, bottom sheet, list tiles, inputs).
3. Build the 7 signature components (DESIGN.md §8) and a GalleryScreen showing each in all states,
   light and dark.
4. Create app/lib/main_preview.dart (fake repository, no plugins) with go_router routes to the gallery
   and each screen, then build the Pay screen and the Confirm sheet.

For every screen follow the loop in app/AGENTS.md: plan → build → `make preview` → screenshot at
390×844 and 360×800, light and dark → run the DESIGN.md §10 checklist and fix what it catches → repeat
once → widget + golden tests → `make check` → commit → git push origin ui/main.

Show me the screenshots in your walkthrough after each screen. When you are unsure between two
designs, choose the quieter one.
```

### Antigravity: loop prompts

- **Next screen:** `Run make sync-main, then build the next screen in DESIGN.md §9 using the loop in app/AGENTS.md. Show screenshots.`
- **De-AI pass:** `Review every screen against DESIGN.md §2 and §10 as a strict senior designer from a bank. List each violation with the file and line, then fix them all. Show before/after screenshots.`
- **Issues:** `Check gh issue list --label ui. Fix each one in your area, reference the issue in the commit, push, and close it.`

---

## B. Claude Code: kickoff (in the `clutch` folder, start with plan mode: Shift+Tab)

```
Read CLAUDE.md (it imports AGENTS.md and docs/PLAN.md) and the full plan linked in docs/PLAN.md.
You are the engine, data and integration engineer. Antigravity is building the UI in parallel on
branch ui/main against FakeClutchRepository, so the contract in packages/clutch_contract must stay
stable: additive changes only, and keep the fake in sync.

Make a plan for these phases, show it to me, then execute phase by phase with small commits and
`make check` passing before each push to main.

Phase 0 (today): review and finalise packages/clutch_contract (it is a starting skeleton; fix gaps,
add the catalogue models), push it, and create the catalogue JSON schema in packages/clutch_engine.

Phase 1: the engine. Implement resolveMerchant (UPI QR parsing incl. pa/pn/mc/am, person vs merchant),
recommend (filters, then value = offer + rewards + milestone + fee waiver − fees, ties, reasons,
"why not", working lines), applyPayment, dueAlerts, priceChanges, exactly as docs/PLAN.md describes.
Golden tests with hand-checked ₹ for each rule.

Phase 2: catalogue. Hand-enter the first 10 cards from each bank's own product page / MITC PDF.
Every number gets source.url and verified_at. Anything you can't verify goes to
docs/catalogue-gaps.md, never guessed. Use a subagent to double-check each card against its source.

Phase 3: app/lib/data and app/lib/app. drift database, RealClutchRepository on top of the engine,
providers and router that switch Fake/Real, UPI handoff via url_launcher, notifications + WorkManager,
home_widget data writes. Then run `make sync-ui`, wire Antigravity's screens to the real repository by
changing providers only, and push.

Phase 4: pipeline/ and a new PUBLIC repo clutch-data: crawler (httpx, 1 request per domain, 2–5 s
delay, ETag + content hash), daily GitHub Actions cron, local-LLM extraction via Ollama, validators
(schema, sanity bounds, every number must appear in the source text), PR-per-change flow, and the
app's catalogue fetch with conditional GET.

Phase 5: categoriser (scikit-learn logistic regression on char n-grams, weights exported to JSON,
inference in Dart inside the engine).

Never edit app/lib/ui. If the UI needs a change, open a `ui` issue with the exact request.
```

### Claude Code: loop prompts

- **Integrate:** `Run make sync-ui. Fix anything broken in your area, wire any new screens to real data through providers only, open ui issues for anything else, then push main and summarise what changed.`
- **Contract request:** `Check gh issue list --label contract. Implement each additively, update FakeClutchRepository, push main, comment on and close the issue.`
- **Accuracy:** `Add 20 more golden tests from real scenarios (caps, excluded MCCs, offers with min spend, milestone crossings, UPI-ineligible cards). Report any engine bug they find before fixing it.`
