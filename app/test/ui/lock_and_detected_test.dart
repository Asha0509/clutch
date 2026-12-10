import 'package:clutch/ui/components/app_lock_gate.dart';
import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/wallet/detected_methods_sheet.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _LockRepo extends FakeClutchRepository {
  _LockRepo({
    this.biometricEnabled = false,
    this.biometricSucceeds = true,
    this.retryWait,
    this.storedPin,
    this.storedPinLength,
  }) : super(now: fixedTestNow);

  bool biometricEnabled;
  bool biometricSucceeds;
  Duration? retryWait;
  String? storedPin;
  int? storedPinLength;

  @override
  Future<bool> appLockEnabled() async => biometricEnabled;

  @override
  Future<bool> hasPin() async => storedPin != null;

  @override
  Future<int?> pinLength() async => storedPinLength;

  @override
  Future<bool> unlockWithPin(String pin) async => pin == storedPin;

  @override
  Future<bool> unlock() async => biometricSucceeds;

  @override
  Future<Duration?> pinRetryIn() async => retryWait;
}

class _DetectedTrackingRepo extends FakeClutchRepository {
  _DetectedTrackingRepo() : super(now: fixedTestNow);

  final List<String> dismissedIds = [];

  @override
  Future<void> dismissDetectedMethod(String id) async {
    dismissedIds.add(id);
  }
}

class _VersionRepo extends FakeClutchRepository {
  _VersionRepo(this._version) : super(now: fixedTestNow);

  final String _version;

  @override
  Future<String?> appVersion() async => _version;
}

class _LiteRepo extends FakeClutchRepository {
  _LiteRepo() : super(now: fixedTestNow);

  @override
  Future<bool> isLiteBuild() async => true;

  @override
  Future<String?> appVersion() async => '0.1.6';

  @override
  Stream<CheckoutHelperStatus> watchCheckoutHelper() => Stream.value(
    const CheckoutHelperStatus(
      available: true,
      serviceOn: false,
      apps: [
        CheckoutApp(
          packageName: 'in.swiggy.android',
          label: 'Swiggy',
          enabled: true,
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('AppLockGate shows child immediately when lock and PIN are off', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _LockRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: const AppLockGate(
          child: Scaffold(body: Center(child: Text('Unlocked home'))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unlocked home'), findsOneWidget);
    expect(find.text('Clutch is locked'), findsNothing);
  });

  testWidgets('AppLockGate enforces PIN, rejects wrong PIN, and unlocks', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _LockRepo(storedPin: '2580');
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: const AppLockGate(
          child: Scaffold(body: Center(child: Text('Unlocked home'))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clutch is locked'), findsOneWidget);
    expect(find.text('Unlocked home'), findsNothing);

    // Enter wrong PIN 1111.
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('1'));
      await tester.pump();
    }
    await tester.tap(find.text('Unlock with PIN'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect PIN. Try again.'), findsOneWidget);
    expect(find.text('Unlocked home'), findsNothing);

    // Enter correct PIN 2580.
    for (final digit in const ['2', '5', '8', '0']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.tap(find.text('Unlock with PIN'));
    await tester.pumpAndSettle();

    expect(find.text('Unlocked home'), findsOneWidget);
    expect(find.text('Clutch is locked'), findsNothing);
  });

  testWidgets('AppLockGate shows countdown and blocks tries during lockout', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _LockRepo(
      storedPin: '2580',
      retryWait: const Duration(seconds: 45),
    );
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: const AppLockGate(
          child: Scaffold(body: Center(child: Text('Unlocked home'))),
        ),
      ),
    );
    // Advance past the 950ms splash animation without waiting out the 45s timer.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Too many tries. Try again in'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Unlock with PIN'),
    );
    expect(button.onPressed, isNull);

    // Dispose AppLockGate cleanly so its periodic retry timer is cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'AppLockGate retries biometric unlock when initial prompt fails',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _LockRepo(biometricEnabled: true, biometricSucceeds: false);
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const AppLockGate(
            child: Scaffold(body: Center(child: Text('Unlocked home'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('Unlock Clutch'), findsOneWidget);

      repo.biometricSucceeds = true;
      await tester.tap(find.text('Unlock Clutch'));
      await tester.pumpAndSettle();

      expect(find.text('Unlocked home'), findsOneWidget);
    },
  );

  testWidgets(
    'DetectedMethodsSheet lists SMS methods, dismisses, and opens Add card',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _DetectedTrackingRepo();
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () => showDetectedMethodsSheet(context),
                  child: const Text('Open detected'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open detected'));
      await tester.pumpAndSettle();

      expect(find.text('We found these in your SMS'), findsOneWidget);
      expect(find.text('HDFC Bank card ••5521'), findsOneWidget);
      expect(find.text('Kotak Mahindra Bank account ••0042'), findsOneWidget);

      // Dismiss the second item (Kotak account).
      await tester.tap(find.text('Not mine').last);
      await tester.pumpAndSettle();
      expect(repo.dismissedIds, ['unknown:KOTAKB:0042']);

      // Tap Add on the first item (HDFC card) -> opens AddCardScreen pre-filled.
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      expect(find.text('Add a card'), findsOneWidget);
      expect(find.text('Card ending ••5521'), findsOneWidget);
      expect(find.text('HDFC Bank Millennia'), findsOneWidget);
    },
  );

  testWidgets('SettingsScreen displays dynamic appVersion from repository', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _VersionRepo('0.2.0-rc1'),
        child: const SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Version 0.2.0-rc1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Version 0.2.0-rc1'), findsOneWidget);
  });

  testWidgets('OnboardingScreen skips SMS step and shows PDF import in Lite', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    var finished = false;
    await tester.pumpWidget(
      buildTestApp(
        repository: _LiteRepo(),
        child: OnboardingScreen(onFinish: () => finished = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Lite skips SMS entirely and starts directly on Wallet (Step 1 of 2).
    expect(find.text('Step 1 of 2 · Add your wallet'), findsOneWidget);
    expect(find.text('Allow bank SMS'), findsNothing);
    expect(find.text('Add credit cards'), findsOneWidget);
    expect(find.text('Import statement PDF'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2 · Protect your data'), findsOneWidget);
    await tester.tap(find.text('Continue to Home'));
    expect(finished, isTrue);
  });

  testWidgets(
    'SettingsScreen hides SMS action & checkout helper and notes Lite build',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(repository: _LiteRepo(), child: const SettingsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Bank SMS import'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Not in this version (Lite). Install the full APK for automatic tracking',
        ),
        findsOneWidget,
      );
      final smsTile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Bank SMS import'),
      );
      expect(smsTile.onTap, isNull);
      expect(find.text('Unparsed SMS report'), findsNothing);
      expect(find.text('Checkout helper'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Version 0.1.6 (Lite)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Version 0.1.6 (Lite)'), findsOneWidget);
    },
  );

  testWidgets(
    'AppLockGate draws exact pinLength dots and auto-submits on last digit (issue #44)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _LockRepo(storedPin: '2580', storedPinLength: 4);

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const AppLockGate(
            child: Scaffold(body: Center(child: Text('UNLOCKED_BODY'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Draws 4 dots (not 6) and omits the Unlock with PIN button.
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(ValueKey('pin-dot-$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pin-dot-4')), findsNothing);
      expect(find.text('Unlock with PIN'), findsNothing);

      // Wrong 4-digit PIN auto-submits and shows error.
      for (final d in ['1', '1', '1', '1']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Incorrect PIN. Try again.'), findsOneWidget);
      expect(find.text('UNLOCKED_BODY'), findsNothing);

      // Right 4-digit PIN auto-unlocks without tapping any OK button.
      for (final d in ['2', '5', '8', '0']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('UNLOCKED_BODY'), findsOneWidget);
    },
  );

  testWidgets(
    'AppLockGate with null pinLength draws one dot per typed digit and keeps Unlock button (issue #44)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _LockRepo(storedPin: '12345', storedPinLength: null);

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const AppLockGate(
            child: Scaffold(body: Center(child: Text('LEGACY_UNLOCKED'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No empty dots initially, Unlock button kept.
      expect(find.byKey(const ValueKey('pin-dot-0')), findsNothing);
      expect(find.text('Unlock with PIN'), findsOneWidget);

      // Typing 3 digits draws exactly 3 filled dots.
      for (final d in ['1', '2', '3']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('pin-dot-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin-dot-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin-dot-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin-dot-3')), findsNothing);

      // Finish typing 4, 5 -> does NOT auto-submit, unlocks when button tapped.
      await tester.tap(find.text('4'));
      await tester.pump();
      await tester.tap(find.text('5'));
      await tester.pumpAndSettle();
      expect(find.text('LEGACY_UNLOCKED'), findsNothing);

      await tester.tap(find.text('Unlock with PIN'));
      await tester.pumpAndSettle();
      expect(find.text('LEGACY_UNLOCKED'), findsOneWidget);
    },
  );
}
