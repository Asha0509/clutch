import 'dart:async';

import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _GmailTestRepo extends FakeClutchRepository {
  _GmailTestRepo() : super(now: fixedTestNow);

  bool connected = false;
  Completer<bool>? pendingConnect;
  bool connectResult = true;
  int connectCalls = 0;
  int disconnectCalls = 0;

  @override
  Stream<DataSourceStatus> watchDataSources() => Stream.value(
    DataSourceStatus(
      importedCount: 47,
      statementImports: 2,
      gmailConnected: connected,
      lastGmailSyncAt: connected
          ? fixedTestNow.subtract(const Duration(minutes: 3))
          : null,
    ),
  );

  @override
  Future<bool> connectGmail() async {
    connectCalls++;
    final pending = pendingConnect;
    final ok = pending != null ? await pending.future : connectResult;
    if (ok) connected = true;
    return ok;
  }

  @override
  Future<void> disconnectGmail() async {
    disconnectCalls++;
    connected = false;
  }
}

void main() {
  group('Issue #38 — Connect Gmail (Settings, consent sheet, Onboarding)', () {
    testWidgets(
      'Settings Gmail row opens consent sheet, shows reading state, connects, and disconnects',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final pending = Completer<bool>();
        final repo = _GmailTestRepo()..pendingConnect = pending;

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Gmail'),
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gmail'), findsOneWidget);
        expect(find.text('Connect Gmail'), findsOneWidget);

        await tester.tap(find.text('Gmail'));
        await tester.pumpAndSettle();

        expect(find.text('Read bank emails from Gmail'), findsOneWidget);
        expect(find.textContaining('From 1 January'), findsOneWidget);
        expect(
          find.text(
            "Google will warn that the app isn't verified yet. Tap Continue there.",
          ),
          findsOneWidget,
        );
        expect(find.text('Not now'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pump();

        expect(find.text('Reading your bank emails…'), findsOneWidget);
        expect(repo.connectCalls, 1);

        pending.complete(true);
        await tester.pumpAndSettle();

        expect(find.text('Connected · last read 3 min ago'), findsOneWidget);
        expect(find.text('Disconnect'), findsOneWidget);

        await tester.tap(find.text('Disconnect'));
        await tester.pumpAndSettle();

        expect(repo.disconnectCalls, 1);
        expect(find.text('Connect Gmail'), findsOneWidget);
      },
    );

    testWidgets(
      'connectGmail returning false stops loading and shows beta tester message',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _GmailTestRepo()..connectResult = false;

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Gmail'),
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gmail'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "Couldn't connect Gmail. During the beta, only testers added by the Clutch team can connect it.",
          ),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );

    testWidgets(
      'Onboarding SMS step offers optional skippable Gmail button with same consent sheet',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _GmailTestRepo();

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const OnboardingScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Set up automatically'));
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Also read bank emails (Gmail)'),
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Also read bank emails (Gmail)'));
        await tester.pumpAndSettle();

        expect(find.text('Read bank emails from Gmail'), findsOneWidget);

        // Skippable via Not now.
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(find.text('Read bank emails from Gmail'), findsNothing);
        expect(repo.connectCalls, 0);
      },
    );
  });
}
