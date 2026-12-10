import 'dart:async';

import 'package:clutch/ui/components/app_lock_gate.dart';
import 'package:clutch/ui/components/brand_logo.dart';
import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/screens/pay/pay_screen.dart';
import 'package:clutch/ui/screens/settings/statement_import_sheet.dart';
import 'package:clutch/ui/theme/clutch_theme.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _LockTestRepo extends FakeClutchRepository {
  _LockTestRepo({this.pinEnabled = true}) : super(now: fixedTestNow);

  bool pinEnabled;
  bool throwOnCheck = false;
  Completer<bool>? pendingLockCheck;
  Duration? Function()? customSinceBoot;

  @override
  Future<Duration?> sinceBoot() async =>
      customSinceBoot != null ? customSinceBoot!() : super.sinceBoot();

  @override
  Future<bool> appLockEnabled() async {
    if (pendingLockCheck != null) return pendingLockCheck!.future;
    if (throwOnCheck) throw Exception('DB unavailable');
    return false;
  }

  @override
  Future<bool> hasPin() async {
    if (throwOnCheck) throw Exception('DB unavailable');
    return pinEnabled;
  }

  @override
  Future<bool> unlockWithPin(String pin) async => pin == '1234';

  @override
  Future<Duration?> pinRetryIn() async => null;

  @override
  Future<List<StatementImport>> pickStatements() async => const [
    StatementImport(
      id: 'shared-1',
      number: 1,
      problem: StatementProblem.whichCard,
    ),
  ];
}

Widget _wrapLockGate({
  required _LockTestRepo repo,
  required DateTime Function() clock,
}) {
  return ProviderScope(
    overrides: [
      clutchRepositoryProvider.overrideWithValue(repo),
      clockProvider.overrideWithValue(clock),
    ],
    child: MaterialApp(
      theme: ClutchTheme.light,
      home: const AppLockGate(
        child: Scaffold(body: Center(child: Text('SECRET_CONTENT'))),
      ),
    ),
  );
}

Future<void> _unlockWithPin1234(WidgetTester tester) async {
  for (final d in ['1', '2', '3', '4']) {
    await tester.tap(find.text(d));
    await tester.pump();
  }
  await tester.tap(find.text('Unlock with PIN'));
  await tester.pumpAndSettle();
}

void main() {
  group('Issue #33 — AppLockGate clock, stopwatch, cover-first', () {
    testWidgets('moving phone clock back 1 hour while paused asks for PIN', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      var now = DateTime(2026, 12, 8, 12, 0, 0);
      final repo = _LockTestRepo(pinEnabled: true);

      await tester.pumpWidget(_wrapLockGate(repo: repo, clock: () => now));
      await tester.pumpAndSettle();

      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('SECRET_CONTENT'), findsNothing);

      await _unlockWithPin1234(tester);
      expect(find.text('SECRET_CONTENT'), findsOneWidget);

      // Pause, move clock back 1 hour, resume -> must relock.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.subtract(const Duration(hours: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('SECRET_CONTENT'), findsNothing);
    });

    testWidgets('resuming after 31s asks for PIN; resuming after 5s does not', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      var now = DateTime(2026, 12, 8, 12, 0, 0);
      final repo = _LockTestRepo(pinEnabled: true);

      await tester.pumpWidget(_wrapLockGate(repo: repo, clock: () => now));
      await tester.pumpAndSettle();
      await _unlockWithPin1234(tester);
      expect(find.text('SECRET_CONTENT'), findsOneWidget);

      // Pause and resume after 5 s -> stays unlocked.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('SECRET_CONTENT'), findsOneWidget);

      // Pause and resume after 31 s -> relocks.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 31));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('SECRET_CONTENT'), findsNothing);
    });

    testWidgets(
      'covers content immediately on resume before DB check completes and stays covered if read throws',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        var now = DateTime(2026, 12, 8, 12, 0, 0);
        final repo = _LockTestRepo(pinEnabled: true);

        await tester.pumpWidget(_wrapLockGate(repo: repo, clock: () => now));
        await tester.pumpAndSettle();
        await _unlockWithPin1234(tester);
        expect(find.text('SECRET_CONTENT'), findsOneWidget);

        // Pause and make appLockEnabled() wait on a Completer.
        final pending = Completer<bool>();
        repo.pendingLockCheck = pending;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        now = now.add(const Duration(seconds: 31));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        // Screen must be covered BEFORE the DB read resolves.
        expect(find.text('SECRET_CONTENT'), findsNothing);

        // Now fail the DB read -> stays covered and offers Try again.
        repo.pendingLockCheck = null;
        repo.throwOnCheck = true;
        pending.completeError(Exception('DB error'));
        await tester.pumpAndSettle();

        expect(find.text('SECRET_CONTENT'), findsNothing);
        expect(find.text('Try again'), findsOneWidget);

        // Retry succeeds -> shows PIN prompt.
        repo.throwOnCheck = false;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.text('Clutch is locked'), findsOneWidget);
        expect(find.text('SECRET_CONTENT'), findsNothing);
      },
    );
  });

  group('Issue #33 — Nice to have: UPI ID on Pay, Shared from another app', () {
    testWidgets('PayScreen shows scanned UPI ID under shop name', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          child: const PayScreen(
            initialMerchant: Merchant(
              name: 'Chai Point',
              category: SpendCategory.dining,
              upiId: 'chaipoint@okaxis',
            ),
            initialChannel: PayChannel.upiQr,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chai Point'), findsOneWidget);
      expect(find.text('chaipoint@okaxis'), findsOneWidget);
    });

    testWidgets(
      'StatementImportSheet shows Shared from another app when autoStart is true',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _LockTestRepo();

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: FilledButton(
                  onPressed: () => showBatchStatementImportSheet(
                    context,
                    ref,
                    autoStart: true,
                  ),
                  child: const Text('Open shared'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open shared'));
        await tester.pumpAndSettle();

        expect(find.text('Shared from another app'), findsOneWidget);
        expect(find.text('Which card or account is this for?'), findsOneWidget);
      },
    );
  });

  group('Issue #35 — sinceBoot() relock & BrandSplashOverlay tagline', () {
    testWidgets(
      'sinceBoot() jumping 31s relocks even when wall clock shows 5s',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        var now = DateTime(2026, 12, 8, 12, 0, 0);
        var boot = const Duration(minutes: 10);
        final repo = _LockTestRepo(pinEnabled: true)
          ..customSinceBoot = () => boot;

        await tester.pumpWidget(_wrapLockGate(repo: repo, clock: () => now));
        await tester.pumpAndSettle();
        await _unlockWithPin1234(tester);
        expect(find.text('SECRET_CONTENT'), findsOneWidget);

        // Pause, move wall clock forward only 5s, but sinceBoot jumps 31s.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        now = now.add(const Duration(seconds: 5));
        boot += const Duration(seconds: 31);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('Clutch is locked'), findsOneWidget);
        expect(find.text('SECRET_CONTENT'), findsNothing);
      },
    );

    testWidgets(
      'sinceBoot() returning null relocks even when wall clock is 5s',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        var now = DateTime(2026, 12, 8, 12, 0, 0);
        final repo = _LockTestRepo(pinEnabled: true)
          ..customSinceBoot = () => null;

        await tester.pumpWidget(_wrapLockGate(repo: repo, clock: () => now));
        await tester.pumpAndSettle();
        await _unlockWithPin1234(tester);
        expect(find.text('SECRET_CONTENT'), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        now = now.add(const Duration(seconds: 5));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('Clutch is locked'), findsOneWidget);
        expect(find.text('SECRET_CONTENT'), findsNothing);
      },
    );

    testWidgets(
      'BrandSplashOverlay renders tagline inside Material with no underline and larger size',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(
          MaterialApp(
            theme: ClutchTheme.light,
            builder: (_, child) =>
                BrandSplashOverlay(child: child ?? const SizedBox.shrink()),
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        final taglineFinder = find.text(
          'Your cards owe you money. We collect.',
        );
        expect(taglineFinder, findsOneWidget);
        expect(
          find.ancestor(of: taglineFinder, matching: find.byType(Material)),
          findsWidgets,
        );
        final text = tester.widget<Text>(taglineFinder);
        expect(text.style?.decoration, TextDecoration.none);
        expect(text.style?.fontSize, greaterThanOrEqualTo(17));
        await tester.pumpAndSettle();
      },
    );
  });
}
