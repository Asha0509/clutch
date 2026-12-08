# Clutch server (PocketBase)

**Not used (founder, 2026-12-08): we go straight to Supabase before about 25 outside users. Kept as a reference for the tables and rules.** It holds emails and usage counts only, never spending (SPEC §1.4).

**Not yet run against a real PocketBase.** The app side is tested against a stand-in (`app/test/usage_test.dart`). Run the checks below first.

## Run
1. Put the `pocketbase` program in this folder (version 0.40.6, check its SHA-256 against the release's `checksums.txt`).
2. `./pocketbase serve` (listens on 127.0.0.1:8090 and applies `pb_migrations/`).
3. Open the link it prints and create the admin login yourself: a long password from a password manager.
4. Phones need a fixed `https://` address that reaches this computer. Don't open port 8090 to the internet directly.
   Behind a proxy, set the trusted proxy header in Settings, or all phones share one rate limit.
5. Build the app with `--dart-define=CLUTCH_SERVER=https://...`. Without it the app has no login and sends nothing.

Back up `pb_data/` (it is not in git). If the computer is off, phones keep their counts and send them later.

## Where to look (admin dashboard)
- `report_testers`: each tester, last seen, active days, minutes, setup reached, suggestions shown and followed
- `report_days`: people active per day
- `report_use`: screens, "Was this right?" answers and crashes, by app version

## Check before testers use it
- [ ] One tester can't list, read or change another's data, or add events for them
- [ ] Nobody without the admin login can read `testers`, `events` or the reports
- [ ] Deleting an account removes its events
- [ ] An event with other fields or free text (₹, @) is refused or stored without them
- [ ] Too many sign-ups from one address are refused
