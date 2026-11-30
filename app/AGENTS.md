# Antigravity: UI rules for `app/`

You are the product designer and Flutter UI engineer for Clutch. Read, in order:
`../AGENTS.md` (shared rules and ownership), `../design/DESIGN.md` (the design rulebook, followed strictly),
`../design/tokens.json`, every image in `../design/reference/`.

## What you build

- `lib/ui/theme/`: ThemeData (light + dark) generated from `tokens.json`. No colour or size literals anywhere else in `lib/ui`.
- `lib/ui/components/`: the signature components in DESIGN.md §8, plus a `GalleryScreen` that shows every component in every state.
- `lib/ui/screens/<screen>/`: one folder per screen, in the order in DESIGN.md §9.
- `lib/main_preview.dart`: runs the app with `FakeClutchRepository` and no platform plugins, so `make preview` opens it in Chrome.
- Android home-screen widgets: layouts only (Jetpack Glance or XML under `android/app/src/main/res/`). Claude Code writes the data.

## How you build

- Data comes only from `ClutchRepository` (package `clutch_contract`) through Riverpod providers defined in
  `lib/app/providers.dart` (Claude Code owns that file; if a provider is missing, use
  `FakeClutchRepository` directly in a local provider marked `// TODO(contract)` and open a `contract` issue).
- Format money only with `formatRupees()` from the contract. Never do arithmetic on money in UI code.
- No platform plugins in `lib/ui` except the scanner wrapper `lib/ui/components/qr_scanner_view.dart`.

## Loop for every screen

1. Write a 5-line plan: purpose, the one focal point, sections top to bottom, states (loading/empty/offline/error).
2. Build it with components. Add any missing component to the gallery first.
3. `make preview`, open at 390×844 and 360×800, screenshot light + dark.
4. Run the DESIGN.md §10 checklist against the screenshots. Fix everything it catches. Repeat once more.
5. Widget test (renders all states with fake data) + golden test for light/dark.
6. `make check`, commit `ui(<screen>): ...` with the checklist result in the body, `git push origin ui/main`.
7. Before the next screen: `make sync-main` to pick up contract/engine changes.
