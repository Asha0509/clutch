import 'package:clutch/ui/screens/spends/emis_screen.dart';
import 'package:clutch/ui/screens/spends/spends_screen.dart';
import 'package:clutch/ui/screens/spends/transactions_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _SpendsTrackingRepo extends FakeClutchRepository {
  _SpendsTrackingRepo({
    this.customSummary,
    this.customSubscriptions,
    this.customEmis,
    this.customTransactions,
  }) : super(now: fixedTestNow);

  final SpendsSummary? customSummary;
  final List<Subscription>? customSubscriptions;
  final List<Emi>? customEmis;
  final List<Transaction>? customTransactions;

  final List<({String merchant, bool? fixed})> fixedCalls = [];
  final List<({String id, SpendTag tag})> tagCalls = [];
  final List<({String id, bool stillUsing})> subAnswers = [];
  final List<Emi> savedEmis = [];

  @override
  Stream<SpendsSummary> watchSpends(DateTime from, DateTime to) =>
      customSummary != null
      ? Stream.value(customSummary!)
      : super.watchSpends(from, to);

  @override
  Stream<List<Subscription>> watchSubscriptions() => customSubscriptions != null
      ? Stream.value(customSubscriptions!)
      : super.watchSubscriptions();

  @override
  Stream<List<Emi>> watchEmis() =>
      customEmis != null ? Stream.value(customEmis!) : super.watchEmis();

  @override
  Stream<List<Transaction>> watchTransactions(TransactionQuery query) =>
      customTransactions != null
      ? Stream.value(customTransactions!)
      : super.watchTransactions(query);

  @override
  Future<void> setFixedSpend(String merchant, bool? fixed) async {
    fixedCalls.add((merchant: merchant, fixed: fixed));
    await super.setFixedSpend(merchant, fixed);
  }

  @override
  Future<void> setTransactionTag(String transactionId, SpendTag tag) async {
    tagCalls.add((id: transactionId, tag: tag));
    await super.setTransactionTag(transactionId, tag);
  }

  @override
  Future<void> answerSubscription(String id, {required bool stillUsing}) async {
    subAnswers.add((id: id, stillUsing: stillUsing));
    await super.answerSubscription(id, stillUsing: stillUsing);
  }

  @override
  Future<void> saveEmi(Emi emi) async {
    if (emi.name.trim().isEmpty ||
        emi.instalmentPaise < 1 ||
        emi.instalments < 1) {
      throw ArgumentError('Name, monthly amount and instalments are required.');
    }
    savedEmis.add(emi);
    await super.saveEmi(emi);
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets(
    'SpendsScreen shows fixed/variable, per-card categories, hides personal-only tags, and answers subscriptions',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final sub = Subscription(
        id: 'sub-1',
        merchant: 'Netflix',
        amountPaise: rupees(649),
        cadence: Cadence.monthly,
        nextChargeOn: DateTime(2026, 12, 15),
        methodId: 'c1',
        cancelTip: 'Cancel in Netflix Account → Membership.',
        stillUsing: null,
      );
      final stoppedSub = Subscription(
        id: 'sub-2',
        merchant: 'Old Gym',
        amountPaise: rupees(1000),
        cadence: Cadence.monthly,
        nextChargeOn: DateTime(2026, 12, 20),
        methodId: 'c1',
        cancelTip: 'Email support@oldgym.in.',
        stillUsing: false,
      );
      final repo = _SpendsTrackingRepo(
        customSummary: SpendsSummary(
          from: DateTime(2026, 12, 1),
          to: DateTime(2027, 1, 1),
          totalPaise: rupees(15000),
          fixedPaise: rupees(5000),
          variablePaise: rupees(10000),
          fixedMerchants: [
            MerchantTotal(
              merchant: 'Airtel Broadband',
              totalPaise: rupees(1500),
              count: 1,
            ),
          ],
          byTag: {SpendTag.personal: rupees(15000)},
          byCategory: {
            SpendCategory.dining: rupees(15500),
            SpendCategory.travel: -rupees(500),
          },
          byMethod: {'HDFC Millennia': rupees(15000)},
          byMethodCategory: {
            'HDFC Millennia': {SpendCategory.dining: rupees(15000)},
          },
          emiMonthlyPaise: rupees(4500),
        ),
        customSubscriptions: [sub, stoppedSub],
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: SpendsScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Personal-only byTag section is hidden.
      expect(find.text('Work, personal & savings'), findsNothing);

      // Fixed & variable: tap Fixed -> Count as variable calls setFixedSpend(merchant, false).
      await tester.scrollUntilVisible(
        find.text('Fixed & variable'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Fixed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fixed'));
      await tester.pumpAndSettle();

      expect(find.text('Airtel Broadband'), findsOneWidget);
      await tester.tap(find.text('Count as variable'));
      await tester.pumpAndSettle();
      expect(repo.fixedCalls, hasLength(1));
      expect(repo.fixedCalls.single.merchant, 'Airtel Broadband');
      expect(repo.fixedCalls.single.fixed, isFalse);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Negative refund category renders with minus.
      final negText = formatRupees(-rupees(500));
      await tester.scrollUntilVisible(
        find.text(negText),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(negText), findsOneWidget);

      // Tap card in "By card" -> opens per-card category breakdown.
      await tester.scrollUntilVisible(
        find.text('HDFC Millennia'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();
      expect(find.text('Spending by category on this card'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Subscriptions: "Still using it?" Yes/No + stopped subscription savings (no Cancel button).
      await tester.scrollUntilVisible(
        find.text('Still using it?'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('No'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(repo.subAnswers, hasLength(1));
      expect(repo.subAnswers.single.id, 'sub-1');
      expect(repo.subAnswers.single.stillUsing, isFalse);

      await tester.scrollUntilVisible(
        find.text('Stopping it saves ₹12,000 a year'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Stopping it saves ₹12,000 a year'), findsOneWidget);
      expect(find.text('Email support@oldgym.in.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Cancel'), findsNothing);
    },
  );

  testWidgets(
    'TransactionsScreen edits tag via setTransactionTag and Fixed every month via setFixedSpend',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _SpendsTrackingRepo();
      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const TransactionsScreen()),
      );
      await tester.pumpAndSettle();

      // Tap first transaction to open detail sheet.
      await tester.tap(find.text('Swiggy').first);
      await tester.pumpAndSettle();

      expect(find.text('Fixed every month'), findsOneWidget);
      expect(
        find.text('Applies to every payment to this merchant.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      expect(repo.tagCalls, hasLength(1));
      expect(repo.tagCalls.single.tag, SpendTag.work);

      await tester.tap(find.text('Fixed every month'));
      await tester.pumpAndSettle();
      expect(repo.fixedCalls, hasLength(1));
      expect(repo.fixedCalls.single.merchant, 'Swiggy');
      expect(repo.fixedCalls.single.fixed, isTrue);
    },
  );

  testWidgets(
    'EmisScreen adds EMI with and without price, shows ArgumentError on bad EMI, and shows cost detail',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final emiWithPrice = Emi(
        id: 'e-1',
        name: 'iPhone',
        instalmentPaise: rupees(7000),
        instalments: 12,
        firstDueOn: DateTime(2026, 9, 5),
        pricePaise: rupees(78000),
        feesPaise: rupees(235),
      );
      final emiNoPrice = Emi(
        id: 'e-2',
        name: 'Bike loan',
        instalmentPaise: rupees(4000),
        instalments: 6,
        firstDueOn: DateTime(2026, 10, 5),
      );
      final finishedEmi = Emi(
        id: 'e-3',
        name: 'Old TV',
        instalmentPaise: rupees(2000),
        instalments: 3,
        firstDueOn: DateTime(2026, 1, 5),
      );
      final repo = _SpendsTrackingRepo(
        customEmis: [emiWithPrice, emiNoPrice, finishedEmi],
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: EmisScreen(emiMonthlyPaise: rupees(11000)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('₹11,000 a month'), findsOneWidget);
      expect(
        find.text(
          "EMIs aren't added to your spending. Their payments are already in it.",
        ),
        findsOneWidget,
      );
      expect(find.text('Finished'), findsOneWidget);

      // Detail with price -> "Costs ₹6,235 more than the price".
      await tester.tap(find.text('iPhone'));
      await tester.pumpAndSettle();
      expect(find.text('Costs ₹6,235 more than the price'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Detail without price -> "Add the price to see what it really costs."
      await tester.tap(find.text('Bike loan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add the price to see what it really costs.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Bad EMI -> shows ArgumentError on form.
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Save EMI'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Save EMI'));
      await tester.pumpAndSettle();
      expect(
        find.text('Name, monthly amount and instalments are required.'),
        findsOneWidget,
      );
      expect(repo.savedEmis, isEmpty);

      // Valid EMI without price saves cleanly.
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Laptop');
      await tester.enterText(fields.at(1), '5000');
      await tester.enterText(fields.at(2), '6');
      await tester.scrollUntilVisible(
        find.text('Save EMI'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Save EMI'));
      await tester.pumpAndSettle();
      expect(repo.savedEmis, hasLength(1));
      expect(repo.savedEmis.single.name, 'Laptop');
      expect(repo.savedEmis.single.pricePaise, isNull);
    },
  );

  testWidgets(
    'SpendsScreen explains refunds vs spending and when refunds exceed spending (issue #43)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // 1. Refunds > 0 but <= spentPaise.
      final partialRefundRepo = _SpendsTrackingRepo(
        customSummary: SpendsSummary(
          from: DateTime(2026, 12, 1),
          to: DateTime(2027, 1, 1),
          totalPaise: rupees(7000),
          spentPaise: rupees(10000),
          refundsPaise: rupees(3000),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: partialRefundRepo,
          child: const SpendsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('₹7,000'), findsWidgets);
      expect(find.text('₹10,000 spent · ₹3,000 refunded'), findsOneWidget);
      expect(
        find.text(
          'More came back than you spent this period (refunds for earlier purchases)',
        ),
        findsNothing,
      );

      // 2. Refunds > spentPaise -> total is ₹0 with clear explanation, not empty state.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final moreRefundedRepo = _SpendsTrackingRepo(
        customSummary: SpendsSummary(
          from: DateTime(2026, 12, 1),
          to: DateTime(2027, 1, 1),
          totalPaise: 0,
          spentPaise: rupees(2000),
          refundsPaise: rupees(5500),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(repository: moreRefundedRepo, child: const SpendsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('₹0'), findsWidgets);
      expect(find.text('₹2,000 spent · ₹5,500 refunded'), findsOneWidget);
      expect(
        find.text(
          'More came back than you spent this period (refunds for earlier purchases)',
        ),
        findsOneWidget,
      );
      expect(find.text('No spends tracked yet'), findsNothing);
    },
  );

  testWidgets(
    'TransactionsScreen shows excluded card bill payment with its note (issue #43)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _SpendsTrackingRepo(
        customTransactions: [
          Transaction(
            id: 'tx-bill',
            at: DateTime(2026, 12, 1, 10, 0),
            amountPaise: rupees(18450),
            merchant: 'HDFC Card Bill',
            category: SpendCategory.other,
            methodId: 'a1',
            methodLabel: 'HDFC Savings',
            excluded: true,
            note: 'Card bill payment: not counted as spending',
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const TransactionsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('HDFC Card Bill'), findsOneWidget);
      expect(find.textContaining('Excluded'), findsOneWidget);
      expect(
        find.text('Card bill payment: not counted as spending'),
        findsOneWidget,
      );
    },
  );
}
