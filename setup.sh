#!/usr/bin/env bash
# Clutch one-time setup. Run from inside the unzipped `clutch` folder (Mac/Linux terminal, or Git Bash on Windows):
#   chmod +x setup.sh && ./setup.sh            # creates private GitHub repo "clutch"
#   ./setup.sh my-repo-name                    # or pick another repo name
#
# What it does:
#   1. checks your tools (git, gh, flutter, dart>=3.9, python3, node optional)
#   2. creates the Flutter app in app/ (Android only) and adds the packages we chose
#   3. installs the official Dart/Flutter agent skills (if node is present)
#   4. makes the first commit, creates the PRIVATE GitHub repo and pushes main
#   5. creates branch ui/main and a git worktree ../clutch-ui for Antigravity
#   6. installs the official Dart/Flutter plugin into Claude Code (if `claude` is installed)
# Safe to re-run: every step skips itself if already done.
set -euo pipefail

REPO_NAME="${1:-clutch}"
ORG_ID="in.clutchapp"
ROOT="$(cd "$(dirname "$0")" && pwd)"
UI_DIR="$(dirname "$ROOT")/clutch-ui"

say()  { printf "\n\033[1;34m==> %s\033[0m\n" "$*"; }
warn() { printf "\033[1;33m[warn]\033[0m %s\n" "$*"; }
need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing: $1. Install: $2"; exit 1; }; }

cd "$ROOT"

say "1/6 Checking tools"
need git     "https://git-scm.com"
need gh      "https://cli.github.com  (then run: gh auth login)"
need flutter "https://docs.flutter.dev/get-started/install"
need dart    "comes with Flutter"
# Python: on Windows the command is often `python`, and `python3` can be a Store stub that does nothing.
PY=""
for c in python3 python py; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys; assert sys.version_info >= (3, 10)" >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "Missing: Python 3.10+. Install: https://www.python.org (tick 'Add to PATH')"; exit 1; }
command -v make >/dev/null 2>&1 || warn "make not found: setup works without it, but install it for make check/preview (Windows: winget install ezwinports.make)"
gh auth status >/dev/null 2>&1 || { echo "Run: gh auth login"; exit 1; }
DART_VER="$(dart --version 2>&1 | sed -E 's/.*version: ([0-9]+)\.([0-9]+).*/\1.\2/')"
DART_MAJ="${DART_VER%%.*}"; DART_MIN="${DART_VER#*.}"
if [ "$DART_MAJ" -lt 3 ] || { [ "$DART_MAJ" -eq 3 ] && [ "$DART_MIN" -lt 9 ]; }; then
  echo "Dart $DART_VER found; need 3.9+ (for the Dart MCP server). Run: flutter upgrade"; exit 1
fi
command -v node >/dev/null 2>&1 || warn "node not found: skipping Dart agent skills + Playwright MCP (install Node 20+ later)"

say "2/6 Creating the Flutter app (Android + web for fast previews)"
if [ ! -f app/pubspec.yaml ]; then
  flutter create --org "$ORG_ID" --project-name clutch --platforms android,web --empty app
fi
(
  cd app
  flutter pub add flutter_riverpod go_router drift drift_flutter mobile_scanner home_widget workmanager \
    flutter_local_notifications url_launcher fl_chart local_auth intl path_provider
  flutter pub add 'clutch_contract:{"path":"../packages/clutch_contract"}'
  flutter pub add 'clutch_engine:{"path":"../packages/clutch_engine"}'
  flutter pub add --dev drift_dev build_runner
  mkdir -p lib/ui lib/data lib/app assets/fonts
)
(cd packages/clutch_contract && dart pub get >/dev/null)
(cd packages/clutch_engine && dart pub get >/dev/null)

say "Python env for pipeline/ and categoriser/"
if [ ! -d pipeline/.venv ]; then
  "$PY" -m venv pipeline/.venv
  VBIN=pipeline/.venv/bin; [ -d "$VBIN" ] || VBIN=pipeline/.venv/Scripts   # Windows uses Scripts/
  "$VBIN/python" -m pip install -q --upgrade pip || warn "pip upgrade failed"
  "$VBIN/python" -m pip install -q httpx selectolax pdfplumber pydantic jsonschema scikit-learn \
    || warn "Python packages failed; Claude Code can install them later"
fi

say "3/6 Agent skills (Dart/Flutter official)"
if command -v npx >/dev/null 2>&1 && [ ! -d .agents/skills ]; then
  npx -y skills add dart-lang/skills --skill '*' --agent universal --yes || warn "skills install failed; retry later"
fi

say "4/6 First commit + private GitHub repo"
if [ ! -d .git ]; then
  git init -b main
  git add -A
  git commit -m "chore: bootstrap Clutch monorepo (contract, engine stub, app shell, rules)"
fi
if ! git remote get-url origin >/dev/null 2>&1; then
  gh repo create "$REPO_NAME" --private --source=. --remote=origin --push
  gh label create ui --color F2A33A --description "Needs Antigravity (UI)" 2>/dev/null || true
  gh label create contract --color 15213D --description "Change to clutch_contract" 2>/dev/null || true
  gh label create engine --color 2EC4B6 --description "Needs Claude Code (engine/data)" 2>/dev/null || true
fi

say "5/6 Branch ui/main + worktree for Antigravity at $UI_DIR"
if ! git show-ref --verify --quiet refs/heads/ui/main; then
  git branch ui/main main
  git push -u origin ui/main
fi
if [ ! -d "$UI_DIR" ]; then
  git worktree add "$UI_DIR" ui/main
fi

say "6/6 Claude Code plugin (Dart/Flutter official)"
if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add flutter/agent-plugins || warn "marketplace add failed; run it inside Claude Code"
  claude plugin install dart-flutter@dart-flutter || warn "plugin install failed; run it inside Claude Code"
else
  warn "claude not found. Later run: claude plugin marketplace add flutter/agent-plugins && claude plugin install dart-flutter@dart-flutter"
fi

cat <<EOF

Done.
  Claude Code  ->  cd "$ROOT" && claude        (branch main)
  Antigravity  ->  open folder "$UI_DIR"        (branch ui/main)
Then paste the kickoff prompts from PROMPTS.md.
Antigravity: install "Dart" from Settings > Customizations > MCP store if it isn't picked up from .agents/mcp_config.json.
EOF
