.PHONY: play-aab check format analyze test preview run demo demo-apk sync-ui sync-main catalogue extract schema

PKGS := packages/clutch_contract packages/clutch_engine

check: format analyze test

format:
	dart format --output=none --set-exit-if-changed packages $(wildcard app/lib app/test)

analyze:
	@for p in $(PKGS); do (cd $$p && dart pub get >/dev/null && dart analyze --fatal-infos) || exit 1; done
	cd packages/clutch_sms_inbox && flutter pub get >/dev/null && flutter analyze --fatal-infos
	cd app && flutter pub get >/dev/null && flutter analyze

test:
	@for p in $(PKGS); do (cd $$p && dart test) || exit 1; done
	# Goldens are rendered on Windows (Antigravity); pixel diffs on Linux are font
	# rasterisation, not regressions. Antigravity runs them; make check skips them.
	cd app && if [ -d test ]; then flutter test --exclude-tags golden; fi
	cd pipeline && uv run -q --with pytest python -I -m pytest -q test_extract.py
	cd pipeline && uv run -q --with pytest --with cryptography==50.0.2 --with jsonschema==4.26.0 python -I -m pytest -q test_sign.py

# UI on Chrome with fake data (Antigravity's fast visual loop)
preview:
	cd app && flutter run -d chrome -t lib/main_preview.dart --web-browser-flag=--window-size=390,844

# Real app on a connected Android device or emulator
run:
	cd app && flutter run --flavor full -t lib/main.dart

# Interactive demo: the real app on a sample wallet held in memory (nothing saved)
demo:
	cd app && flutter run --flavor demo -t lib/main_demo.dart

demo-apk:
	cd app && flutter build apk --release --flavor demo -t lib/main_demo.dart
	@echo "Demo APK: app/build/app/outputs/flutter-apk/app-demo-release.apk"

# Play Store bundle: full without the checkout helper (not published yet)
play-aab:
	cd app && flutter build appbundle --release --flavor play -t lib/main.dart
	@echo "Bundle: app/build/app/outputs/bundle/playRelease/app-play-release.aab"

# Claude Code: bring Antigravity's UI work into main and check it
sync-ui:
	git fetch origin
	git merge --no-ff origin/ui/main -m "merge: ui/main into main"
	$(MAKE) check

# Antigravity: bring engine/contract work into ui/main
sync-main:
	git fetch origin
	git merge origin/main -m "merge: main into ui/main"

# The catalogue lives in the public clutch-data repo (checked out next to this one).
# Ship the last signed version as the app's seed catalogue.
catalogue:
	cd ../clutch-data && git pull -q --ff-only
	uv run -q --script pipeline/sign_catalogue.py --seed app/lib/data/seed/catalogue.json

# The engine owns the schema; clutch-data keeps a copy for its validators.
schema:
	cp packages/clutch_engine/schema/catalogue.schema.json ../clutch-data/schema/

# Local LLM extraction of changed bank pages into a clutch-data PR (Ollama on the Windows host)
extract:
	uv run --script pipeline/extract.py --data ../clutch-data
