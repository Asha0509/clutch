# Clutch: starter repo

One monorepo, two agents working in parallel:

```
~/code/
├── clutch/        ← Claude Code works here (branch main): engine, data, integration, pipeline
└── clutch-ui/     ← Antigravity works here (branch ui/main, a git worktree of the same repo): UI
```

Both push to the same private GitHub repo. Claude Code pulls the UI in with `make sync-ui` and wires
it to real data. Antigravity pulls engine/contract updates with `make sync-main`. The two agents talk
to each other through GitHub issues labelled `ui`, `contract` and `engine`.

## Steps

1. **Install once:** Flutter (stable; it brings Dart 3.9+), Android Studio + an emulator, Git,
   GitHub CLI (`gh auth login`), Python 3.11+, Node 20+. On Windows, use WSL or Git Bash for `setup.sh`.
2. Unzip this into `~/code/clutch` and run:
   ```bash
   cd ~/code/clutch && chmod +x setup.sh && ./setup.sh
   ```
   That creates the Flutter app, installs packages and agent skills, makes the private GitHub repo,
   and creates the `../clutch-ui` worktree.
3. **Reference screenshots (15 minutes, the biggest quality lever):** put 10–15 screenshots from
   apps people trust with money in `design/reference/`, then commit and push. Good sources: Zerodha Kite,
   Google Pay, Apple Wallet, Revolut, Monzo, Jupiter. Pick screens with lists, amounts and confirmations,
   not marketing pages. Antigravity copies a *feel* far better from images than from words.
4. **Antigravity:** open `~/code/clutch-ui`, check the Dart MCP server is on
   (Settings → Customizations → MCP), paste prompt A from `PROMPTS.md`.
5. **Claude Code:** `cd ~/code/clutch && claude`, plan mode (Shift+Tab), paste prompt B.
6. **The loop:** Antigravity pushes a screen → you tell Claude Code "Integrate" → Claude Code merges,
   wires and pushes → Antigravity runs `make sync-main` before its next screen.

## Free add-ons worth installing

| Tool | Add-on | Why |
|---|---|---|
| Both | **Dart & Flutter MCP server** (`dart mcp-server`, already configured in `.mcp.json` and `.agents/mcp_config.json`) | Analyzer errors, hot reload, runtime errors, pub search, inside the agent |
| Both | **Official Dart/Flutter agent skills** (`setup.sh` installs them into `.agents/skills`) | Flutter best practices from the Dart team |
| Claude Code | **dart-flutter plugin** (`setup.sh` installs it) | Same skills + MCP, packaged for Claude Code |
| Claude Code | **Playwright MCP** (in `.mcp.json`, needs Node) | Lets Claude Code drive a real browser while building scrapers for JavaScript-heavy bank pages |
| Claude Code | `gh` CLI (no MCP needed) | Issues, PRs, repo creation |
| Antigravity | Built-in browser + screenshots | `make preview` runs the UI on Chrome with fake data so Antigravity can see and critique its own screens |
| Laptop | **Ollama** + an open 7–8B instruct model | Free local LLM for reading bank PDFs (phase 4) |

Flutter packages (all open source, added by `setup.sh`): flutter_riverpod, go_router, drift + drift_flutter,
mobile_scanner, home_widget, workmanager, flutter_local_notifications, url_launcher, fl_chart, local_auth, intl.

## Files that steer the agents

| File | Read by | Purpose |
|---|---|---|
| `AGENTS.md` | both | Architecture, ownership, git workflow, hard rules |
| `CLAUDE.md` | Claude Code | Its role and rules; imports AGENTS.md and docs/PLAN.md |
| `app/AGENTS.md` | Antigravity | Its role and the per-screen loop |
| `design/DESIGN.md` + `tokens.json` | Antigravity | The trust-first design system and banned AI-looking patterns |
| `packages/clutch_contract` | both | Models + `ClutchRepository` + fake data. The only bridge between UI and engine |
| `PROMPTS.md` | you | Kickoff and loop prompts |


## Three ways to run it

| Command | What it is |
|---|---|
| `make run` | **The real app.** Your cards and payments, stored on the phone. Fetches the catalogue from [clutch-data](https://github.com/Asha0509/clutch-data). |
| `make demo` / `make demo-apk` | **Interactive demo.** The same real app (engine, catalogue, every screen) on a sample wallet with two months of payments, held in memory. Everything responds; nothing is saved. |
| `make preview` | UI preview on Chrome with fixed fake data, for design work. |
