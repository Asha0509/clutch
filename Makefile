.PHONY: check format analyze test preview run sync-ui sync-main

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
