import 'package:clutch/ui/screens/alerts/alerts_screen.dart';
import 'package:clutch/ui/screens/alerts/bank_change_screen.dart';
import 'package:clutch/ui/screens/insights/insights_screen.dart';
import 'package:clutch/ui/screens/insights/missed_savings_screen.dart';
import 'package:clutch/ui/screens/offers/offer_detail_screen.dart';
import 'package:clutch/ui/screens/offers/offers_screen.dart';
import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/spends/spends_screen.dart';
import 'package:clutch/ui/screens/spends/transactions_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _TrackingRepo extends FakeClutchRepository {
  _TrackingRepo() : super(now: fixedTestNow);

  String? dismissedAlertId;
  bool deletedAll = false;

  @override
  Future<void> dismissAlert(String alertId) async {
    dismissedAlertId = alertId;
  }

  @override
  Future<void> deleteAllData() async {
    deletedAll = true;
  }
}

class _PositiveChangeRepo extends FakeClutchRepository {
  _PositiveChangeRepo() : super(now: fixedTestNow);

  @override
  Future<BankChange> bankChange(String id) async => BankChange(
    id: id,
    cardLabel: 'Axis ACE',
    headline: 'Monthly cashback cap raised from ₹500 to ₹750',
    effectiveOn: DateTime(2027, 1, 1),
    impactPaisePerYear: -rupees(1200),
    basis: 'Based on your last 90 days of bill payments.',
    diffs: const [
      RuleDiff(label: 'Monthly cap', before: '₹500', after: '₹750'),
    ],
    actions: const [],
    sourceUrl: Uri.parse('https://example.com/bank-notice'),
    verifiedAt: fixedTestNow,
  );
}

class _EmptyAccuracyRepo extends FakeClutchRepository {
  _EmptyAccuracyRepo() : super(now: fixedTestNow);

  @override
  Future<List<PointsAccuracy>> pointsAccuracy() async => const [];
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('OffersScreen lists offers and navigates to detail', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    String? navigated;
    await tester.pumpWidget(
      buildTestApp(child: OffersScreen(onNavigate: (l) => navigated = l)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Croma'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);

    await tester.tap(find.text('Croma'));
    expect(navigated, '/offers/o1');
  });

  testWidgets('OfferDetailScreen shows terms and source', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(child: const OfferDetailScreen(offerId: 'o1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Minimum spend'), findsOneWidget);
    expect(find.text('₹15,000'), findsOneWidget);
    expect(find.text('HDFC Millennia'), findsOneWidget);
  });

  testWidgets('InsightsScreen switches period and renders breakdowns', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(child: InsightsScreen(onNavigate: (_) {})),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved over default card'), findsOneWidget);
    expect(find.text('₹1,240'), findsOneWidget);
    expect(find.text('Policy changes'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bank tie-ups & discounts'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bank tie-ups & discounts'), findsOneWidget);

    await tester.tap(find.text('Quarter'));
    await tester.pumpAndSettle();
    expect(find.text('Saved over default card'), findsOneWidget);
  });

  testWidgets(
    'InsightsScreen shows How accurate is Clutch? card and empty state',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      String? navigated;
      await tester.pumpWidget(
        buildTestApp(child: InsightsScreen(onNavigate: (l) => navigated = l)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('How accurate is Clutch?'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('How accurate is Clutch?'), findsOneWidget);
      expect(find.text('2.8% off'), findsOneWidget);
      expect(find.text('2 cycles compared'), findsOneWidget);

      await tester.ensureVisible(find.text('2.8% off'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2.8% off'));
      expect(navigated, '/cards/c1');

      // Empty accuracy list links to statement import in Settings.
      navigated = null;
      await tester.pumpWidget(
        buildTestApp(
          repository: _EmptyAccuracyRepo(),
          child: InsightsScreen(onNavigate: (l) => navigated = l),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
      );
      expect(navigated, '/settings');
    },
  );

  testWidgets(
    'InsightsScreen shows How accurate is Clutch? card and empty state',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      String? navigated;
      await tester.pumpWidget(
        buildTestApp(child: InsightsScreen(onNavigate: (l) => navigated = l)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('How accurate is Clutch?'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('How accurate is Clutch?'), findsOneWidget);
      expect(find.text('2.8% off'), findsOneWidget);
      expect(find.text('2 cycles compared'), findsOneWidget);

      await tester.ensureVisible(find.text('2.8% off'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2.8% off'));
      expect(navigated, '/cards/c1');

      // Empty accuracy list links to statement import in Settings.
      navigated = null;
      await tester.pumpWidget(
        buildTestApp(
          repository: _EmptyAccuracyRepo(),
          child: InsightsScreen(onNavigate: (l) => navigated = l),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          'Import two statements in a row for a points card to see how accurate Clutch is',
        ),
      );
      expect(navigated, '/settings');
    },
  );

  testWidgets('SpendsScreen and TransactionsScreen render SPEC §5 views', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    String? navigated;
    await tester.pumpWidget(
      buildTestApp(child: SpendsScreen(onNavigate: (l) => navigated = l)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total spend'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('By category'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('By category'), findsOneWidget);
    await tester.tap(find.text('Transactions'));
    expect(navigated, '/transactions');

    await tester.pumpWidget(buildTestApp(child: const TransactionsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('All cards'), findsOneWidget);

    await tester.pumpWidget(buildTestApp(child: const MissedSavingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Money left on the table'), findsOneWidget);
    expect(find.text("Estimated with today's caps and offers"), findsOneWidget);
  });

  testWidgets('AlertsScreen dismisses alert via repository', (tester) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _TrackingRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: AlertsScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HDFC is cutting Millennia rewards'), findsOneWidget);
    await tester.tap(find.text('Dismiss').first);
    await tester.pumpAndSettle();

    expect(repo.dismissedAlertId, 'a1');
  });

  testWidgets('BankChangeScreen shows rupee impact, diffs, and actions', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        child: const BankChangeScreen(changeId: 'hdfc-millennia-2027-01'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('−₹640 a year'), findsOneWidget);
    expect(find.text('What changed'), findsOneWidget);
    expect(find.text('What you can do'), findsOneWidget);
    expect(find.text('+₹560 /yr'), findsOneWidget);
  });

  testWidgets('BankChangeScreen shows +₹ impact for bank improvements', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _PositiveChangeRepo(),
        child: const BankChangeScreen(changeId: 'axis-ace-upgrade'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+₹1,200 a year'), findsOneWidget);
  });

  testWidgets('SettingsScreen shows catalogue version and deletes data', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _TrackingRepo();
    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('2026.12.02-1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('2026.12.02-1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Share my pilot stats'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Share my pilot stats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share my pilot stats'));
    await tester.pumpAndSettle();
    expect(find.text('Copy stats to share'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Delete all data'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Delete all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete everything'));
    await tester.pumpAndSettle();

    expect(repo.deletedAll, isTrue);
  });

  testWidgets('SettingsScreen persists theme choice and restores on relaunch', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = FakeClutchRepository(now: fixedTestNow);
    expect(await repo.themeMode(), AppThemeMode.light);

    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    // Switch Appearance to Dark.
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(await repo.themeMode(), AppThemeMode.dark);

    // Cold relaunch with a fresh ProviderScope backed by the same repository.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    final segmented = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(segmented.selected, {ThemeMode.dark});
  });

  testWidgets('OnboardingScreen renders carousel, 3 setup steps and finishes', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    var finished = false;
    await tester.pumpWidget(
      buildTestApp(child: OnboardingScreen(onFinish: () => finished = true)),
    );
    await tester.pumpAndSettle();

    // Phase 1: Brand welcome carousel Frame 1.
    expect(find.text('Your cards owe you money. We collect.'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Phase 2 · Step 1: Choice (automatic or manual).
    expect(find.text('Set up automatically'), findsOneWidget);
    await tester.tap(find.text("I'll add my cards myself"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Phase 2 · Step 2: Wallet + live sample.
    expect(find.text('Example with your cards'), findsOneWidget);
    expect(find.text('Add credit cards'), findsOneWidget);
    expect(find.text('Add a bank account'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Phase 2 · Step 3: Security + finish.
    await tester.tap(find.text('Continue to Home'));
    expect(finished, isTrue);
  });

  testWidgets('SettingsScreen manages App PIN via bottom sheet', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = FakeClutchRepository(now: fixedTestNow);
    await tester.pumpWidget(
      buildTestApp(repository: repo, child: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('App PIN'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('App PIN'), findsOneWidget);
    await tester.tap(find.text('App PIN'));
    await tester.pumpAndSettle();

    expect(find.text('Set an app PIN'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '2468');
    await tester.enterText(fields.at(1), '1111');
    await tester.tap(find.text('Save PIN'));
    await tester.pumpAndSettle();
    expect(find.text('New PINs do not match.'), findsOneWidget);
    expect(await repo.hasPin(), isFalse);

    await tester.enterText(fields.at(1), '2468');
    await tester.tap(find.text('Save PIN'));
    await tester.pumpAndSettle();
    expect(await repo.hasPin(), isTrue);
    expect(await repo.unlockWithPin('2468'), isTrue);
  });

  for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'InsightsScreen golden 390x844_${mode.name}',
      tags: ['golden'],
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: InsightsScreen(onNavigate: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/insights_390x844_${mode.name}.png'),
        );
      },
    );

    testWidgets(
      'BankChangeScreen golden 390x844_${mode.name}',
      tags: ['golden'],
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: const BankChangeScreen(changeId: 'hdfc-millennia-2027-01'),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/bank_change_390x844_${mode.name}.png'),
        );
      },
    );
  }
}
