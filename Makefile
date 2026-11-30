.PHONY: check format analyze test preview run sync-ui sync-main catalogue extract

PKGS := packages/clutch_contract packages/clutch_engine

check: format analyze test

format:
	dart format --output=none --set-exit-if-changed packages $(wildcard app/lib app/test)

analyze:
	@for p in $(PKGS); do (cd $$p && dart pub get >/dev/null && dart analyze --fatal-infos) || exit 1; done
	cd app && flutter pub get >/dev/null && flutter analyze

test:
	@for p in $(PKGS); do (cd $$p && dart test) || exit 1; done
	cd app && if [ -d test ]; then flutter test; fi
	cd pipeline && uv run -q --with pytest python -I -m pytest -q test_extract.py
	cd pipeline/clutch-data && uv run -q --group dev pytest -q

# UI on Chrome with fake data (Antigravity's fast visual loop)
preview:
	cd app && flutter run -d chrome -t lib/main_preview.dart --web-browser-flag=--window-size=390,844

# Real app on a connected Android device or emulator
run:
	cd app && flutter run -t lib/main.dart

# Claude Code: bring Antigravity's UI work into main and check it
sync-ui:
	git fetch origin
	git merge --no-ff origin/ui/main -m "merge: ui/main into main"
	$(MAKE) check

# Antigravity: bring engine/contract work into ui/main
sync-main:
	git fetch origin
	git merge origin/main -m "merge: main into ui/main"

# Build catalogue.json from pipeline/catalogue and copy it into the app's seed
catalogue:
	python3 pipeline/build_catalogue.py --seed

# Local LLM extraction of changed bank pages into a clutch-data PR (Ollama on the Windows host)
extract:
	python3 pipeline/extract.py --data ../clutch-data
