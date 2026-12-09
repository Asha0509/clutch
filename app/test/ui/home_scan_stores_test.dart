import 'package:clutch/ui/components/qr_scanner_view.dart';
import 'package:clutch/ui/screens/home/home_screen.dart';
import 'package:clutch/ui/screens/scan/scan_screen.dart';
import 'package:clutch/ui/screens/stores/store_search_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _EmptyDashboardRepo extends FakeClutchRepository {
  _EmptyDashboardRepo() : super(now: fixedTestNow);

  @override
  Stream<DashboardSummary> watchDashboard() => Stream.value(
    const DashboardSummary(
      savedThisMonthPaise: 0,
      savedThisYearPaise: 0,
      savedTodayPaise: 0,
      todaysBest: [],
      topAlerts: [],
    ),
  );
}

class _ErrorDashboardRepo extends FakeClutchRepository {
  _ErrorDashboardRepo() : super(now: fixedTestNow);

  @override
  Stream<DashboardSummary> watchDashboard() => Stream.error(Exception('boom'));
}

class _UpiPendingRepo extends FakeClutchRepository {
  _UpiPendingRepo({required this.pending, this.openWithoutAmountResult = true})
    : super(now: fixedTestNow);

  final PendingPayment pending;
  bool openWithoutAmountResult;
  final List<Merchant> retriedMerchants = [];
  int resolveCalls = 0;
  int startPaymentCalls = 0;

  @override
  Stream<List<PendingPayment>> watchPendingPayments() =>
      Stream.value([pending]);

  @override
  Future<bool> openPayAppWithoutAmount(Merchant merchant) async {
    retriedMerchants.add(merchant);
    return openWithoutAmountResult;
  }

  @override
  Future<String> startPayment(
    Purchase purchase, {
    required String suggestedMethodId,
  }) async {
    startPaymentCalls++;
    return super.startPayment(purchase, suggestedMethodId: suggestedMethodId);
  }

  @override
  Future<void> resolvePendingPayment(
    String id, {
    required bool paid,
    String? methodId,
  }) async {
    resolveCalls++;
  }
}

class _ClosestRewardsRepo extends FakeClutchRepository {
  _ClosestRewardsRepo(this._rewards) : super(now: fixedTestNow);

  final List<MilestoneStatus> _rewards;

  @override
  Future<List<MilestoneStatus>> closestRewards() async => _rewards;
}

class _RatingPendingRepo extends FakeClutchRepository {
  _RatingPendingRepo({required this.pending}) : super(now: fixedTestNow);

  final PendingPayment pending;
  final List<({String suggestedMethodId, SuggestionProblem? problem})> ratings =
      [];

  @override
  Stream<List<PendingPayment>> watchPendingPayments() =>
      Stream.value([pending]);

  @override
  Future<void> resolvePendingPayment(
    String id, {
    required bool paid,
    String? methodId,
  }) async {}

  @override
  Future<void> rateSuggestion(
    Purchase purchase, {
    required String suggestedMethodId,
    SuggestionProblem? problem,
  }) async {
    ratings.add((suggestedMethodId: suggestedMethodId, problem: problem));
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('HomeScreen renders summary, picks, milestone, and alerts', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    String? navigated;
    await tester.pumpWidget(
      buildTestApp(child: HomeScreen(onNavigate: (loc) => navigated = loc)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved this month'), findsOneWidget);
    expect(find.text('₹1,240'), findsOneWidget);
    expect(find.text("Today's best card"), findsOneWidget);
    expect(find.text('Axis ACE · Updated'), findsOneWidget);

    await tester.tap(find.text('Scan'));
    expect(navigated, '/scan');
  });

  testWidgets('HomeScreen empty state prompts to add a card', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _EmptyDashboardRepo(),
        child: HomeScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add a card'), findsOneWidget);
  });

  testWidgets('HomeScreen error state offers retry', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _ErrorDashboardRepo(),
        child: HomeScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load your summary'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'HomeScreen works at 360dp with font scale 1.3 without overflow',
    (tester) async {
      await setViewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        buildTestApp(textScale: 1.3, child: HomeScreen(onNavigate: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ScanScreen resolves sample QR to Merchant', (tester) async {
    await setViewport(tester, const Size(390, 844));
    Merchant? resolved;
    await tester.pumpWidget(
      buildTestApp(
        child: ScanScreen(
          useStubCamera: true,
          onResolved: (m) => resolved = m,
          onSearchStore: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Torch'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    await tester.tap(find.text('Torch'));
    await tester.pumpAndSettle();
    expect(find.text('Torch on'), findsOneWidget);

    await tester.tap(find.text('Sample: Croma QR'));
    await tester.pumpAndSettle();

    expect(resolved?.name, 'Croma');
  });

  testWidgets('ScanScreen rejects non-UPI QR codes with an error message', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    Merchant? resolved;
    await tester.pumpWidget(
      buildTestApp(
        child: ScanScreen(
          useStubCamera: true,
          onResolved: (m) => resolved = m,
          onSearchStore: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scanner = tester.widget<QrScannerView>(find.byType(QrScannerView));
    scanner.onDetect('https://example.com/menu');
    await tester.pumpAndSettle();

    expect(resolved, isNull);
    expect(find.textContaining('not a UPI payment QR code'), findsOneWidget);
  });

  testWidgets('StoreSearchScreen filters and supports custom store name', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    Merchant? picked;
    await tester.pumpWidget(
      buildTestApp(child: StoreSearchScreen(onSelected: (m) => picked = m)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Croma'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Local Bakery');
    await tester.pumpAndSettle();

    expect(find.text('Use "Local Bakery"'), findsOneWidget);
    await tester.tap(find.text('Use "Local Bakery"'));
    expect(picked?.name, 'Local Bakery');
  });

  testWidgets(
    'HomeScreen with pending payment opens Did-you-pay sheet and resolves',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = FakeClutchRepository(
        now: fixedTestNow,
        withPendingPayment: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Sheet opens automatically on Home with the pending payment title.
      expect(find.text('Did you pay Swiggy ₹560?'), findsWidgets);
      expect(find.text('Yes, with another card'), findsOneWidget);

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      // Sheet resolved and dismissed cleanly without ListTile/Material error.
      expect(find.text('Yes, with another card'), findsNothing);
    },
  );

  testWidgets('HomeScreen Share button opens zero-PII savings share sheet', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(child: HomeScreen(onNavigate: (_) {})),
    );
    await tester.pumpAndSettle();

    expect(find.text('Share'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(find.text('Share your savings'), findsOneWidget);
    expect(find.text('Copy summary'), findsOneWidget);
    expect(
      find.text('Estimated against my default card · Zero bank logins'),
      findsOneWidget,
    );
  });

  testWidgets(
    'HomeScreen UPI retry without amount: hidden for non-UPI, calls once, copies on false, keeps pending',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // Non-UPI card tap pending payment: must NOT show UPI retry action.
      final cardPendingRepo = _UpiPendingRepo(
        pending: PendingPayment(
          id: 'p-card',
          purchase: Purchase(
            merchant: const Merchant(
              name: 'Croma',
              category: SpendCategory.electronics,
              confidence: 0.98,
            ),
            amountPaise: 25000,
            channel: PayChannel.cardTap,
            at: fixedTestNow.subtract(const Duration(minutes: 15)),
          ),
          suggestedMethodId: 'c1',
          startedAt: fixedTestNow.subtract(const Duration(minutes: 15)),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: cardPendingRepo,
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('UPI app refused it? Try again'), findsNothing);

      // Tear down first HomeScreen cleanly so the second mounts fresh.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // UPI QR pending payment WITH upiId: shows retry + amount hint.
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final upiPendingRepo = _UpiPendingRepo(
        pending: PendingPayment(
          id: 'p-upi',
          purchase: Purchase(
            merchant: const Merchant(
              name: 'Chai Point',
              category: SpendCategory.dining,
              upiId: 'chai@okaxis',
              confidence: 0.95,
            ),
            amountPaise: 25000,
            channel: PayChannel.upiQr,
            at: fixedTestNow.subtract(const Duration(minutes: 12)),
          ),
          suggestedMethodId: 'c3',
          startedAt: fixedTestNow.subtract(const Duration(minutes: 12)),
        ),
        openWithoutAmountResult: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: upiPendingRepo,
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Type ₹250 in your UPI app.'), findsWidgets);
      expect(find.text('UPI app refused it? Try again'), findsWidgets);

      // Tap the visible retry button inside the open Did-you-pay sheet.
      await tester.tap(
        find.text('UPI app refused it? Try again').hitTestable().first,
      );
      await tester.pumpAndSettle();

      expect(upiPendingRepo.retriedMerchants, hasLength(1));
      expect(upiPendingRepo.retriedMerchants.single.upiId, 'chai@okaxis');
      expect(upiPendingRepo.resolveCalls, 0);
      expect(upiPendingRepo.startPaymentCalls, 0);
      expect(find.text('Did you pay Chai Point ₹250?'), findsWidgets);

      // False case copies UPI ID, shows SnackBar, and keeps pending payment.
      upiPendingRepo.openWithoutAmountResult = false;
      await tester.tap(
        find.text('UPI app refused it? Try again').hitTestable().first,
      );
      await tester.pumpAndSettle();

      expect(upiPendingRepo.retriedMerchants, hasLength(2));
      expect(copiedText, 'chai@okaxis');
      expect(
        find.text(
          'No UPI app opened. Copied chai@okaxis — open your UPI app to pay.',
        ),
        findsOneWidget,
      );
      expect(upiPendingRepo.resolveCalls, 0);
      expect(upiPendingRepo.startPaymentCalls, 0);
    },
  );

  testWidgets(
    'HomeScreen Closest to a reward: handles 0, 1, fake (spend + count), and 4+ rows with See all',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      String? navigated;

      // Default fake returns 2 rows (1 spend + 1 payment-count).
      await tester.pumpWidget(
        buildTestApp(child: HomeScreen(onNavigate: (loc) => navigated = loc)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Closest to a reward'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Closest to a reward'), findsOneWidget);
      expect(find.text('See all'), findsNothing);
      expect(find.text('₹37,500 more by 20 Dec'), findsOneWidget);
      expect(
        find.textContaining('more payments of ₹1,500+ by'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('₹37,500 more by 20 Dec'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('₹37,500 more by 20 Dec'));
      expect(navigated, '/cards/c1');

      // 0 rows -> falls back to "Next milestone" (summary.nextMilestone).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          repository: _ClosestRewardsRepo(const []),
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Next milestone'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Next milestone'), findsOneWidget);
      expect(find.text('Closest to a reward'), findsNothing);

      // 1 row -> shows Closest to a reward with no See all.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final singleMilestone = MilestoneStatus(
        cardId: 'c1',
        cardLabel: 'HDFC Millennia',
        rewardLabel: '₹1,000 voucher',
        spentPaise: rupees(95000),
        thresholdPaise: rupees(100000),
        endsOn: DateTime(2026, 12, 31),
        onTrack: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: _ClosestRewardsRepo([singleMilestone]),
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Closest to a reward'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('₹5,000 more by 31 Dec'), findsOneWidget);
      expect(find.text('See all'), findsNothing);

      // 4+ rows -> caps at 3 on Home and "See all" opens full list.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final fourRewards = [
        for (var i = 1; i <= 4; i++)
          MilestoneStatus(
            cardId: 'card-$i',
            cardLabel: 'Card $i',
            rewardLabel: 'Reward $i',
            spentPaise: rupees(90000 - i * 1000),
            thresholdPaise: rupees(100000),
            endsOn: DateTime(2026, 12, 31),
            onTrack: true,
          ),
      ];
      await tester.pumpWidget(
        buildTestApp(
          repository: _ClosestRewardsRepo(fourRewards),
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Closest to a reward'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('See all'), findsOneWidget);
      expect(find.text('Card 1'), findsOneWidget);
      expect(find.text('Card 4'), findsNothing);

      await tester.ensureVisible(find.text('See all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(find.text('Card 4'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen Did-you-pay sheet asks suggestion rating after Yes and skips for person',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // Non-person pending payment -> shows rating after confirming Yes.
      final merchantRepo = _RatingPendingRepo(
        pending: PendingPayment(
          id: 'p-rate',
          purchase: Purchase(
            merchant: const Merchant(
              name: 'Swiggy',
              category: SpendCategory.dining,
              confidence: 0.95,
            ),
            amountPaise: rupees(560),
            channel: PayChannel.online,
            at: fixedTestNow.subtract(const Duration(minutes: 12)),
          ),
          suggestedMethodId: 'c1',
          startedAt: fixedTestNow.subtract(const Duration(minutes: 12)),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: merchantRepo,
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Was this suggestion right?'), findsOneWidget);
      expect(
        find.text('Stays on your phone unless you share your debug report.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Thanks'), findsOneWidget);
      expect(merchantRepo.ratings, hasLength(1));
      expect(merchantRepo.ratings.single.suggestedMethodId, 'c1');
      expect(merchantRepo.ratings.single.problem, isNull);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Payment recorded'), findsNothing);

      // Person pending payment -> skips rating completely.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final personRepo = _RatingPendingRepo(
        pending: PendingPayment(
          id: 'p-person',
          purchase: Purchase(
            merchant: const Merchant(
              name: 'Rohan',
              category: SpendCategory.other,
              upiId: 'rohan@okaxis',
              confidence: 1.0,
              isPerson: true,
            ),
            amountPaise: rupees(500),
            channel: PayChannel.upiQr,
            at: fixedTestNow.subtract(const Duration(minutes: 12)),
          ),
          suggestedMethodId: 'b1:upi',
          startedAt: fixedTestNow.subtract(const Duration(minutes: 12)),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: personRepo,
          child: HomeScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Was this suggestion right?'), findsNothing);
      expect(personRepo.ratings, isEmpty);
    },
  );

  for (final size in const [Size(390, 844), Size(360, 800)]) {
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      final label = '${size.width.toInt()}x${size.height.toInt()}_${mode.name}';

      testWidgets('HomeScreen golden $label', tags: ['golden'], (tester) async {
        await setViewport(tester, size);
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: HomeScreen(onNavigate: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_$label.png'),
        );
      });
    }
  }

  for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('ScanScreen golden 390x844_${mode.name}', tags: ['golden'], (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          themeMode: mode,
          child: ScanScreen(
            useStubCamera: true,
            onResolved: (_) {},
            onSearchStore: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/scan_390x844_${mode.name}.png'),
      );
    });

    testWidgets(
      'StoreSearchScreen golden 390x844_${mode.name}',
      tags: ['golden'],
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: StoreSearchScreen(onSelected: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/stores_390x844_${mode.name}.png'),
        );
      },
    );
  }
}
