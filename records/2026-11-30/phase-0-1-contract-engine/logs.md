# Logs: Phases 0–1
Date: 2026-11-30

## Test runs
- Baseline `make check` (run by hand, because `make` isn't installed in WSL): PASS.
- Engine golden suite, first run: 73/74. The one failure was "bad percent-escape in the name still parses".
- After the fix: 74/74. Full check: format, analyze (contract, engine, app) and tests: PASS.

## Errors
### 1. Crash on a malformed QR name
Message: `Invalid argument(s): Invalid URL encoding` (Uri.decodeQueryComponent)
Root cause: Dart throws `ArgumentError` here, not `FormatException`, so the catch never ran.
Fix: `upi.dart` `_decode` now catches `ArgumentError` and keeps the raw text.

## Final result
All tests PASS. Pushed to main.
