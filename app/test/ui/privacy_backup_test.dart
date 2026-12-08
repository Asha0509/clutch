import 'package:clutch/app/app.dart';
import 'package:clutch/ui/components/app_lock_gate.dart';
import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _PrivacyRepo extends FakeClutchRepository {
  _PrivacyRepo({
    this.lockOn = false,
    this.unlockSucceeds = true,
    this.pinOn = false,
    this.retryWait,
  }) : super(now: fixedTestNow);

  bool lockOn;
  bool unlockSucceeds;
  bool pinOn;
  Duration? retryWait;
  int unlockCalls = 0;
  String? importedText;
  String? importedPass;

  @override
  Future<bool> hasPin() async => pinOn;

  @override
  Future<Duration?> pinRetryIn() async => retryWait;

  @override
  Future<bool> unlockWithPin(String pin) async => false;

  @override
  Future<bool> appLockEnabled() async => lockOn;

  @override
  Future<bool> setAppLock(bool enabled) async {
    if (enabled && !unlockSucceeds) return false;
    lockOn = enabled;
    return lockOn;
  }

  @override
  Future<bool> unlock() async {
    unlockCalls++;
    return unlockSucceeds;
  }

  @override
  Future<String> exportBackup(String passphrase) async =>
      'clutch-backup-1:encrypted-$passphrase';

  @override
  Future<void> importBackup(String backup, String passphrase) async {
    if (passphrase != 'good-pass') {
      throw const FormatException('bad passphrase');
    }
    importedText = backup;
    importedPass = passphrase;
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('ClutchApp wraps router with AppLockGate', (tester) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _PrivacyRepo(lockOn: true, unlockSucceeds: false);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Root content')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          clutchRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => fixedTestNow),
        ],
        child: ClutchApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clutch is locked'), findsOneWidget);
    expect(find.text('Root content'), findsNothing);
  });

  testWidgets('AppLockGate blocks child when locked and unlocks on success', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _PrivacyRepo(lockOn: true, unlockSucceeds: false);
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: const AppLockGate(child: Scaffold(body: Text('Secret home'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clutch is locked'), findsOneWidget);
    expect(find.text('Secret home'), findsNothing);
    expect(repo.unlockCalls, 1);

    repo.unlockSucceeds = true;
    await tester.tap(find.text('Unlock Clutch'));
    await tester.pumpAndSettle();

    expect(find.text('Secret home'), findsOneWidget);
    expect(find.text('Clutch is locked'), findsNothing);
  });

  testWidgets(
    'AppLockGate shows PIN lockout countdown and keeps biometric key active',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _PrivacyRepo(
        lockOn: false,
        pinOn: true,
        unlockSucceeds: true,
        retryWait: const Duration(seconds: 30),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const AppLockGate(child: Scaffold(body: Text('Secret home'))),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Too many tries. Try again in 0:30'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Too many tries. Try again in 0:29'), findsOneWidget);

      // Biometric key stays enabled as the way out.
      await tester.tap(find.bySemanticsLabel('Use biometric / screen lock'));
      await tester.pumpAndSettle();
      expect(find.text('Secret home'), findsOneWidget);
    },
  );

  testWidgets('SettingsScreen toggles app lock via repository', (tester) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _PrivacyRepo(lockOn: false, unlockSucceeds: true);
    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('App lock'));
    await tester.pumpAndSettle();
    expect(repo.lockOn, isTrue);
  });

  testWidgets(
    'SettingsScreen exports encrypted backup after passphrase match',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _PrivacyRepo();
      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const SettingsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Export encrypted backup'));
      await tester.pumpAndSettle();

      expect(
        find.text('At least 8 characters (3–4 words is safer).'),
        findsOneWidget,
      );

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'short');
      await tester.enterText(fields.at(1), 'short');
      await tester.tap(find.text('Create backup'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Use at least 8 characters. A longer phrase (3–4 words) is safer.',
        ),
        findsOneWidget,
      );

      await tester.enterText(fields.at(0), 'my-secret');
      await tester.enterText(fields.at(1), 'different');
      await tester.tap(find.text('Create backup'));
      await tester.pumpAndSettle();
      expect(find.text('Passphrases do not match.'), findsOneWidget);

      await tester.enterText(fields.at(1), 'my-secret');
      await tester.tap(find.text('Create backup'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("Clutch can't recover either."),
        findsOneWidget,
      );
      expect(find.text('clutch-backup-1:encrypted-my-secret'), findsOneWidget);
      expect(find.text('Copy backup'), findsOneWidget);
    },
  );

  testWidgets('SettingsScreen imports backup and handles FormatException', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _PrivacyRepo();
    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Import encrypted backup'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'clutch-backup-1:payload');
    await tester.enterText(fields.at(1), 'wrong-pass');
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace and import'));
    await tester.pumpAndSettle();

    expect(find.text('Wrong passphrase or damaged backup'), findsOneWidget);
    expect(repo.importedText, isNull);

    await tester.enterText(fields.at(1), 'good-pass');
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace and import'));
    await tester.pumpAndSettle();

    expect(repo.importedText, 'clutch-backup-1:payload');
    expect(repo.importedPass, 'good-pass');
  });
}
