import 'package:clutch/ui/components/app_lock_gate.dart';
import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/theme/clutch_theme.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _NoLock extends FakeClutchRepository {
  _NoLock() : super(now: fixedTestNow);

  @override
  Future<bool> appLockEnabled() async => false;

  @override
  Future<bool> hasPin() =>
      Future.delayed(const Duration(milliseconds: 50), () => false);
}

class _PinLock extends FakeClutchRepository {
  _PinLock() : super(now: fixedTestNow);

  @override
  Future<bool> appLockEnabled() async => false;

  @override
  Future<bool> hasPin() =>
      Future.delayed(const Duration(milliseconds: 50), () => true);

  @override
  Future<bool> unlockWithPin(String pin) async => pin == '9876';

  @override
  Future<Duration?> pinRetryIn() async => null;
}

Future<void> _enterPin9876(WidgetTester t) async {
  for (final d in ['9', '8', '7', '6']) {
    await t.tap(find.text(d));
    await t.pump();
  }
  await t.tap(find.text('Unlock with PIN'));
  await t.pumpAndSettle();
}

void _pauseAndResumeAfter(WidgetTester t, DateTime Function() advanceClock) {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  advanceClock();
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  testWidgets('no PIN: what was typed survives a minute in another app', (
    t,
  ) async {
    var now = DateTime(2026, 12, 8, 12);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          clutchRepositoryProvider.overrideWithValue(_NoLock()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          theme: ClutchTheme.light,
          home: const AppLockGate(child: Scaffold(body: TextField())),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '1234');
    _pauseAndResumeAfter(t, () => now = now.add(const Duration(minutes: 1)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    expect(find.text('1234'), findsOneWidget);
  });

  testWidgets(
    'with PIN: cold start hides child, typed text hidden while locked, preserved after unlock',
    (t) async {
      await setViewport(t, const Size(390, 844));
      var now = DateTime(2026, 12, 8, 12);
      var childBuilds = 0;
      final fieldFocus = FocusNode();
      addTearDown(fieldFocus.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            clutchRepositoryProvider.overrideWithValue(_PinLock()),
            clockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            theme: ClutchTheme.light,
            home: AppLockGate(
              child: Builder(
                builder: (_) {
                  childBuilds++;
                  return Scaffold(body: TextField(focusNode: fieldFocus));
                },
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();

      // Cold start: child has never been built while locked.
      expect(childBuilds, 0);
      expect(find.text('Clutch is locked'), findsOneWidget);

      await _enterPin9876(t);
      expect(childBuilds, 1);

      await t.enterText(find.byType(TextField), '1234');
      await t.pump();
      expect(find.text('1234'), findsOneWidget);
      expect(fieldFocus.hasFocus, isTrue);

      // Pause 1 minute and resume -> relocks, hides typed text, unfocuses keyboard.
      _pauseAndResumeAfter(t, () => now = now.add(const Duration(minutes: 1)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();

      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('1234'), findsNothing);
      expect(fieldFocus.hasFocus, isFalse);

      // Unlock again -> typed text is still there.
      await _enterPin9876(t);
      expect(find.text('1234'), findsOneWidget);
    },
  );

  testWidgets(
    'open bottom sheet and pushed route survive lock, and system back on PIN screen does not pop underneath',
    (t) async {
      await setViewport(t, const Size(390, 844));
      var now = DateTime(2026, 12, 8, 12);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => context.push('/detail'),
                  child: const Text('Go detail'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/detail',
            builder: (context, _) => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('DETAIL_PAGE'),
                    FilledButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        builder: (_) => const SizedBox(
                          height: 160,
                          child: Center(child: Text('OPEN_SHEET_CONTENT')),
                        ),
                      ),
                      child: const Text('Open sheet'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            clutchRepositoryProvider.overrideWithValue(_PinLock()),
            clockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp.router(
            theme: ClutchTheme.light,
            routerConfig: router,
            builder: (_, child) =>
                AppLockGate(child: child ?? const SizedBox.shrink()),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();

      await _enterPin9876(t);

      // Navigate to detail page and open a bottom sheet.
      await t.tap(find.text('Go detail'));
      await t.pumpAndSettle();
      expect(find.text('DETAIL_PAGE'), findsOneWidget);

      await t.tap(find.text('Open sheet'));
      await t.pumpAndSettle();
      expect(find.text('OPEN_SHEET_CONTENT'), findsOneWidget);

      // Pause 1 minute and resume -> relocks, hides both detail page and sheet.
      _pauseAndResumeAfter(t, () => now = now.add(const Duration(minutes: 1)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();

      expect(find.text('Clutch is locked'), findsOneWidget);
      expect(find.text('DETAIL_PAGE'), findsNothing);
      expect(find.text('OPEN_SHEET_CONTENT'), findsNothing);

      // Press system back button while on the PIN screen -> must NOT close the
      // sheet or pop /detail underneath.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Clutch is locked'), findsOneWidget);

      // Unlock -> both the detail page and the open sheet are still there!
      await _enterPin9876(t);
      expect(find.text('OPEN_SHEET_CONTENT'), findsOneWidget);
      expect(find.text('DETAIL_PAGE'), findsOneWidget);
    },
  );
}
