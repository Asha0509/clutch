import 'package:clutch/ui/components/method_row.dart';
import 'package:clutch/ui/screens/pay/confirm_sheet.dart';
import 'package:clutch/ui/screens/pay/pay_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const _croma = Merchant(
  name: 'Croma',
  category: SpendCategory.electronics,
  mcc: '5732',
  confidence: 0.98,
);

class _FailingRepo extends FakeClutchRepository {
  _FailingRepo() : super(now: fixedTestNow);

  @override
  Future<Recommendation> recommend(Purchase purchase) async {
    throw Exception('offline');
  }
}

class _NoteRepo extends FakeClutchRepository {
  _NoteRepo() : super(now: fixedTestNow);

  Purchase? lastPurchase;
  SpendCategory? savedCategory;
  bool openPayAppCalled = false;

  @override
  Future<Recommendation> recommend(Purchase purchase) async {
    lastPurchase = purchase;
    final base = await super.recommend(purchase);
    return Recommendation(
      best: base.best,
      others: base.others,
      catalogueVersion: base.catalogueVersion,
      checkedAt: base.checkedAt,
      sources: base.sources,
      note: 'Rewards likely: the bank may see a different merchant code.',
    );
  }

  @override
  Future<void> setMerchantCategory(
    Merchant merchant,
    SpendCategory category,
  ) async {
    savedCategory = category;
  }

  @override
  Future<bool> openPayApp(Merchant merchant, int amountPaise) async {
    openPayAppCalled = true;
    return false;
  }
}

class _RatingPayRepo extends FakeClutchRepository {
  _RatingPayRepo() : super(now: fixedTestNow);

  final List<({String suggestedMethodId, SuggestionProblem? problem})> ratings =
      [];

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

  testWidgets(
    'PayScreen defaults to empty state when initialMerchant is null',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(buildTestApp(child: const PayScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Scan or search a store'), findsNWidgets(2));
      expect(find.text('Choose a store to continue'), findsOneWidget);
      expect(find.text('Croma'), findsNothing);
    },
  );

  testWidgets(
    'PayScreen renders loaded recommendation and opens WorkingSheet',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          child: PayScreen(
            initialMerchant: _croma,
            initialAmountPaise: rupees(24999),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pay'), findsOneWidget);
      expect(find.text('Use HDFC Millennia · 4321'), findsOneWidget);
      expect(find.text('Open Croma'), findsOneWidget);
      expect(find.text("I'll tap my card (HDFC Millennia)"), findsOneWidget);
      expect(find.text('Already paid? Record it now'), findsOneWidget);

      await tester.tap(find.text('How we worked this out'));
      await tester.pumpAndSettle();
      expect(find.text('Total value'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('SBI SimplyCLICK · 8810'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Other options'), findsOneWidget);
      expect(find.text('SBI SimplyCLICK · 8810'), findsOneWidget);
    },
  );

  testWidgets('PayScreen renders Recommendation.note when present', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _NoteRepo(),
        child: PayScreen(
          initialMerchant: _croma,
          initialAmountPaise: rupees(24999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rewards likely: the bank may see a different merchant code.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Rewards likely: the bank may see a different merchant code.'),
      findsOneWidget,
    );
  });

  testWidgets('PayScreen confirms low-confidence category and saves it', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _NoteRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: PayScreen(
          initialAmountPaise: rupees(1200),
          initialMerchant: const Merchant(
            name: 'Local Cafe',
            category: SpendCategory.other,
            confidence: 0.4,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Confirm category · Other'), findsOneWidget);
    await tester.tap(find.text('Confirm category · Other'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dining'));
    await tester.pumpAndSettle();

    expect(repo.savedCategory, SpendCategory.dining);
  });

  testWidgets('PayScreen UPI handoff copies UPI ID if no app opens', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _NoteRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: PayScreen(
          initialAmountPaise: rupees(1200),
          initialChannel: PayChannel.upiQr,
          initialMerchant: const Merchant(
            name: 'Croma',
            category: SpendCategory.electronics,
            upiId: 'croma.retail@hdfcbank',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pay in UPI app'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repo.openPayAppCalled, isTrue);
    expect(find.textContaining('Copied croma.retail@hdfcbank'), findsOneWidget);
  });

  testWidgets('PayScreen passes isInternational toggle to recommend', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _NoteRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: PayScreen(
          initialMerchant: _croma,
          initialAmountPaise: rupees(24999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Foreign currency / international merchant'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.text('Foreign currency / international merchant'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Foreign currency / international merchant'));
    await tester.pumpAndSettle();

    expect(repo.lastPurchase?.isInternational, isTrue);
  });

  testWidgets('PayScreen empty amount state disables CTA', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        child: const PayScreen(initialMerchant: _croma, initialAmountPaise: 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter an amount'), findsOneWidget);
    expect(find.text('Enter amount to continue'), findsOneWidget);
  });

  testWidgets('PayScreen personal UPI state explains credit card block', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        child: PayScreen(
          initialAmountPaise: rupees(500),
          initialMerchant: const Merchant(
            name: 'Ravi Kumar',
            category: SpendCategory.other,
            upiId: 'ravi.k@okaxis',
            isPerson: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pay from your bank account'), findsOneWidget);
    expect(find.textContaining('personal UPI IDs'), findsOneWidget);
  });

  testWidgets('PayScreen error state offers retry', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        repository: _FailingRepo(),
        child: PayScreen(
          initialMerchant: _croma,
          initialAmountPaise: rupees(24999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not check cards'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('PayScreen works at 360dp with font scale 1.3 without overflow', (
    tester,
  ) async {
    await setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      buildTestApp(
        textScale: 1.3,
        child: PayScreen(
          initialMerchant: _croma,
          initialAmountPaise: rupees(24999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Use HDFC Millennia · 4321'), findsOneWidget);
  });

  testWidgets('ConfirmSheet confirms payment and shows recorded state', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        child: PayScreen(
          initialMerchant: _croma,
          initialAmountPaise: rupees(24999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Already paid? Record it now'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm payment'), findsOneWidget);
    expect(find.byType(ConfirmSheet), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmSheet),
        matching: find.text('Paid with HDFC Millennia'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment recorded'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets(
    'ConfirmSheet rates suggestion (Yes, all 4 No choices, Done without answering, skips person)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // 1. Done works without answering.
      final repo1 = _RatingPayRepo();
      await tester.pumpWidget(
        buildTestApp(
          repository: repo1,
          child: PayScreen(
            initialMerchant: _croma,
            initialAmountPaise: rupees(24999),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Already paid? Record it now'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ConfirmSheet),
          matching: find.text('Paid with HDFC Millennia'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Was this suggestion right?'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(repo1.ratings, isEmpty);

      // 2. Yes saves once with suggested method even if user picked another card.
      final repo2 = _RatingPayRepo();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          repository: repo2,
          child: PayScreen(
            initialMerchant: _croma,
            initialAmountPaise: rupees(24999),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Already paid? Record it now'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ConfirmSheet),
              matching: find.byType(MethodRow),
            )
            .at(1),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ConfirmSheet),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Thanks'), findsOneWidget);
      expect(find.text('Yes'), findsNothing);
      expect(repo2.ratings, hasLength(1));
      expect(repo2.ratings.single.suggestedMethodId, 'c1');
      expect(repo2.ratings.single.problem, isNull);

      // 3. Each of the 4 No choices calls rateSuggestion once with suggested method.
      const cases = <(String, SuggestionProblem)>[
        ("The discount didn't apply", SuggestionProblem.discountMissing),
        ('Rewards or fees were different', SuggestionProblem.rewardsWrong),
        ("The card wasn't accepted", SuggestionProblem.cardNotAccepted),
        ('Something else', SuggestionProblem.other),
      ];
      for (final (label, expectedProblem) in cases) {
        final repo = _RatingPayRepo();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: PayScreen(
              initialMerchant: _croma,
              initialAmountPaise: rupees(24999),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Already paid? Record it now'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(ConfirmSheet),
            matching: find.text('Paid with HDFC Millennia'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('No'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        expect(find.text('Thanks'), findsOneWidget);
        expect(find.text(label), findsNothing);
        expect(repo.ratings, hasLength(1));
        expect(repo.ratings.single.suggestedMethodId, 'c1');
        expect(repo.ratings.single.problem, expectedProblem);
      }

      // 4. Skips rating when purchase is to a person.
      final personRatings = <SuggestionProblem?>[];
      final rec = Recommendation(
        best: const PayOption(
          methodId: 'b1:upi',
          kind: MethodKind.upiFromAccount,
          label: 'HDFC Savings (UPI)',
          valuePaise: 0,
          savedVsDefaultPaise: 0,
          reasonLines: ['Personal UPI transfer'],
        ),
        others: const [],
        catalogueVersion: '2026.12.02-1',
        checkedAt: fixedTestNow,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: ConfirmSheet(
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
                at: fixedTestNow,
              ),
              recommendation: rec,
              onConfirm: (_) async {},
              onRate: (p) async => personRatings.add(p),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paid with HDFC Savings (UPI)'));
      await tester.pumpAndSettle();
      expect(find.text('Payment recorded'), findsOneWidget);
      expect(find.text('Was this suggestion right?'), findsNothing);
      expect(personRatings, isEmpty);
    },
  );

  for (final size in const [Size(390, 844), Size(360, 800)]) {
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      final label = '${size.width.toInt()}x${size.height.toInt()}_${mode.name}';

      testWidgets('PayScreen golden $label', tags: ['golden'], (tester) async {
        await setViewport(tester, size);
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: PayScreen(
              initialMerchant: _croma,
              initialAmountPaise: rupees(24999),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/pay_$label.png'),
        );
      });

      testWidgets('ConfirmSheet golden $label', tags: ['golden'], (
        tester,
      ) async {
        await setViewport(tester, size);
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: PayScreen(
              initialMerchant: _croma,
              initialAmountPaise: rupees(24999),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Already paid? Record it now'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/confirm_$label.png'),
        );
      });
    }
  }
}
