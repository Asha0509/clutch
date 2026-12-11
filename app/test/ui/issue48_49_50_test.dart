import 'dart:async';

import 'package:clutch/ui/screens/cards/card_detail_screen.dart';
import 'package:clutch/ui/screens/home/home_screen.dart';
import 'package:clutch/ui/screens/insights/insights_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/settings/statement_import_sheet.dart';
import 'package:clutch/ui/screens/spends/spends_screen.dart';
import 'package:clutch/ui/screens/spends/transactions_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _GmailStatementsRepo extends FakeClutchRepository {
  _GmailStatementsRepo({
    this.gmailConnected = false,
    this.mailStatementsCompleter,
    this.mailStatementsResult = const [],
    this.noticeText,
  }) : super(now: fixedTestNow);

  bool gmailConnected;
  Completer<List<StatementImport>>? mailStatementsCompleter;
  List<StatementImport> mailStatementsResult;
  String? noticeText;
  int findMailCalls = 0;
  int dismissNoticeCalls = 0;
  int connectGmailCalls = 0;

  @override
  Stream<DataSourceStatus> watchDataSources() => Stream.value(
    DataSourceStatus(
      sms: SmsAccess.granted,
      gmailConnected: gmailConnected,
      lastGmailSyncAt: gmailConnected ? fixedTestNow : null,
    ),
  );

  @override
  Future<List<StatementImport>> findMailStatements() {
    findMailCalls++;
    if (mailStatementsCompleter != null) {
      return mailStatementsCompleter!.future;
    }
    return Future.value(mailStatementsResult);
  }

  @override
  Future<String?> smallPaymentsNotice() async => noticeText;

  @override
  Future<void> dismissSmallPaymentsNotice() async {
    dismissNoticeCalls++;
    noticeText = null;
  }

  @override
  Future<bool> connectGmail() async {
    connectGmailCalls++;
    gmailConnected = true;
    noticeText = null;
    return true;
  }
}

class _CoachRepo extends FakeClutchRepository {
  _CoachRepo(this.state) : super(now: fixedTestNow);

  CoachState state;
  final List<(String, bool)> answers = [];
  TransactionQuery? lastQuery;

  @override
  Future<CoachState> coachTips() async => state;

  @override
  Future<void> answerCoachTip(String id, {required bool useful}) async {
    answers.add((id, useful));
    if (!useful) {
      state = CoachState(
        tips: state.tips.where((t) => t.id != id).toList(),
        monthsLearned: state.monthsLearned,
        monthsNeeded: state.monthsNeeded,
        categorisedPercent: state.categorisedPercent,
        categorisedNeeded: state.categorisedNeeded,
      );
    }
  }

  @override
  Stream<List<Transaction>> watchTransactions(TransactionQuery query) {
    lastQuery = query;
    return super.watchTransactions(query);
  }
}

class _ExpiryCardRepo extends FakeClutchRepository {
  _ExpiryCardRepo(this.expiryMonths) : super(now: fixedTestNow);

  final int? expiryMonths;

  @override
  Stream<CardDetail> watchCardDetail(String cardId) {
    return super
        .watchCardDetail(cardId)
        .map(
          (base) => CardDetail(
            card: base.card,
            spentThisCyclePaise: base.spentThisCyclePaise,
            cycleStart: base.cycleStart,
            cycleEnd: base.cycleEnd,
            nextDueDate: base.nextDueDate,
            duePaise: base.duePaise,
            statements: base.statements,
            milestones: base.milestones,
            caps: base.caps,
            estimatedPoints: base.estimatedPoints,
            statementPoints: base.statementPoints,
            pointsValuePaise: base.pointsValuePaise,
            pointsExpiryMonths: expiryMonths,
            rulesKnown: base.rulesKnown,
            accuracy: base.accuracy,
          ),
        );
  }
}

void main() {
  group('Issue #48 — Gmail statements & small-payments notice', () {
    testWidgets('hides Find statements in Gmail when Gmail is disconnected', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _GmailStatementsRepo(gmailConnected: false);
      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const SettingsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Statement PDF import'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Statement PDF import'));
      await tester.pumpAndSettle();
      expect(find.text('Find statements in Gmail'), findsNothing);

      await tester.tap(find.text('Statement PDF import'));
      await tester.pumpAndSettle();

      expect(find.text('Find statements in Gmail'), findsNothing);
    });

    testWidgets(
      'shows Find statements in Gmail when connected, loading state, and empty state',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final completer = Completer<List<StatementImport>>();
        final repo = _GmailStatementsRepo(
          gmailConnected: true,
          mailStatementsCompleter: completer,
        );
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        final gmailRow = find.text('Find statements in Gmail');
        await tester.scrollUntilVisible(
          gmailRow,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(gmailRow, findsOneWidget);

        await tester.tap(gmailRow);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(repo.findMailCalls, 1);
        expect(
          find.text('Looking for statements in your Gmail…'),
          findsOneWidget,
        );

        completer.complete(const []);
        await tester.pumpAndSettle();

        expect(
          find.text('No statement emails found in the last 12 months.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'statement sheet Find statements in Gmail reuses statement results',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _GmailStatementsRepo(
          gmailConnected: true,
          mailStatementsResult: const [
            StatementImport(id: 's1', number: 1, cardId: 'c1', added: 14),
          ],
        );
        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => FilledButton(
                  onPressed: () => showBatchStatementImportSheet(context, ref),
                  child: const Text('Open import'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open import'));
        await tester.pumpAndSettle();

        expect(find.text('Find statements in Gmail'), findsOneWidget);
        await tester.tap(find.text('Find statements in Gmail'));
        await tester.pumpAndSettle();

        expect(repo.findMailCalls, 1);
        expect(find.text('Statement 1'), findsOneWidget);
        expect(find.text('1 statement read · 14 new payments'), findsOneWidget);
      },
    );

    testWidgets(
      'Home shows small-payments notice, supports dismiss, and hides when null',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _GmailStatementsRepo(
          noticeText: 'Your bank does not SMS payments under ₹500. Connect Gmail so Clutch catches small payments too.',
        );
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const HomeScreen()),
        );
        await tester.pumpAndSettle();

        final noticeFinder = find.textContaining(
          'does not SMS payments under ₹500',
        );
        await tester.scrollUntilVisible(
          noticeFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(noticeFinder, findsOneWidget);
        expect(find.text('Connect Gmail'), findsOneWidget);

        await tester.ensureVisible(find.byTooltip('Dismiss'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Dismiss'));
        await tester.pumpAndSettle();

        expect(repo.dismissNoticeCalls, 1);
        expect(noticeFinder, findsNothing);
      },
    );

    testWidgets(
      'Spends shows small-payments notice and Connect Gmail refreshes notice',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _GmailStatementsRepo(
          noticeText: 'Small payments under ₹500 are not sent by SMS. Connect Gmail to track them.',
        );
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SpendsScreen()),
        );
        await tester.pumpAndSettle();

        final noticeFinder = find.textContaining('Small payments under ₹500');
        await tester.scrollUntilVisible(
          noticeFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(noticeFinder, findsOneWidget);

        await tester.tap(find.text('Connect Gmail'));
        await tester.pumpAndSettle();

        final sheetButton = find.widgetWithText(FilledButton, 'Continue');
        expect(sheetButton, findsOneWidget);
        await tester.ensureVisible(sheetButton);
        await tester.pumpAndSettle();
        await tester.tap(sheetButton);
        await tester.pumpAndSettle();

        expect(repo.connectGmailCalls, 1);
        expect(noticeFinder, findsNothing);
      },
    );
  });

  group('Issue #49 — Savings coach card on Insights', () {
    testWidgets('locked state shows months learning progress only', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _CoachRepo(
        const CoachState(
          monthsLearned: 1,
          monthsNeeded: 3,
          categorisedPercent: 55,
        ),
      );
      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const InsightsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Savings coach'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Learning your spending: 1 of 3 months'),
        findsOneWidget,
      );
      expect(find.text('Not useful'), findsNothing);
    });

    testWidgets(
      'locked state after enough months prompts to fix categories in Transactions',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _CoachRepo(
          const CoachState(
            monthsLearned: 3,
            monthsNeeded: 3,
            categorisedPercent: 62,
            categorisedNeeded: 80,
          ),
        );
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const InsightsScreen()),
        );
        await tester.pumpAndSettle();

        final textFinder = find.text(
          '62% of payments have a category, 80% needed. Fix categories in Transactions.',
        );
        await tester.scrollUntilVisible(
          textFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(textFinder);
        await tester.pumpAndSettle();
        expect(textFinder, findsOneWidget);

        await tester.tap(textFinder);
        await tester.pumpAndSettle();
        expect(find.byType(TransactionsScreen), findsOneWidget);
      },
    );

    testWidgets('unlocked with no tips hides Savings coach completely', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _CoachRepo(
        const CoachState(
          monthsLearned: 4,
          monthsNeeded: 3,
          categorisedPercent: 90,
          tips: [],
        ),
      );
      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const InsightsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Savings coach'), findsNothing);
    });

    testWidgets(
      'unlocked tips render amounts, open filtered Transactions, and handle feedback',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _CoachRepo(
          const CoachState(
            monthsLearned: 4,
            monthsNeeded: 3,
            categorisedPercent: 92,
            tips: [
              CoachTip(
                id: 'tip-dining',
                category: SpendCategory.dining,
                usualPaise: 450000,
                recentPaise: 690000,
                cutPerMonthPaise: 240000,
                monthsAbove: 2,
              ),
              CoachTip(
                id: 'tip-travel',
                category: SpendCategory.travel,
                usualPaise: 300000,
                recentPaise: 450000,
                cutPerMonthPaise: 150000,
                monthsAbove: 1,
              ),
            ],
          ),
        );
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const InsightsScreen()),
        );
        await tester.pumpAndSettle();

        final diningTitle = find.text('Dining is above your usual');
        await tester.scrollUntilVisible(
          diningTitle,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.drag(find.byType(ListView).first, const Offset(0, -250));
        await tester.pumpAndSettle();

        expect(diningTitle, findsOneWidget);
        expect(
          find.text('Usually ₹4,500 a month; 2 of the last 3 months ₹6,900.'),
          findsOneWidget,
        );
        expect(
          find.text('Cut ₹2,400 a month → ₹28,800 a year'),
          findsOneWidget,
        );

        expect(find.text('Travel is above your usual'), findsOneWidget);
        expect(
          find.text('Usually ₹3,000 a month; last month ₹4,500.'),
          findsOneWidget,
        );
        expect(
          find.text('Cut ₹1,500 a month → ₹18,000 a year'),
          findsOneWidget,
        );

        // Mark second tip useful
        final secondUseful = find.text('Useful').last;
        await tester.ensureVisible(secondUseful);
        await tester.pumpAndSettle();
        await tester.tap(secondUseful);
        await tester.pumpAndSettle();
        expect(repo.answers, contains(('tip-travel', true)));
        expect(find.text('Marked useful'), findsOneWidget);

        // Dismiss first tip ("Not useful") -> reloads without it
        final firstNotUseful = find.text('Not useful').first;
        await tester.ensureVisible(firstNotUseful);
        await tester.pumpAndSettle();
        await tester.tap(firstNotUseful);
        await tester.pumpAndSettle();
        expect(repo.answers, contains(('tip-dining', false)));
        expect(find.text('Dining is above your usual'), findsNothing);
        expect(find.text('Travel is above your usual'), findsOneWidget);

        // Tap remaining tip -> opens Transactions pre-filtered to Travel
        final travelTitle = find.text('Travel is above your usual');
        await tester.ensureVisible(travelTitle);
        await tester.pumpAndSettle();
        await tester.tap(travelTitle);
        await tester.pumpAndSettle();
        expect(find.byType(TransactionsScreen), findsOneWidget);
        expect(repo.lastQuery?.categories, [SpendCategory.travel]);
      },
    );
  });

  group('Issue #50 — Card detail points expiry', () {
    testWidgets('shows expiry months when positive', (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _ExpiryCardRepo(24);
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const CardDetailScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("Points last 24 months from the day they're credited"),
        findsOneWidget,
      );
    });

    testWidgets('shows non-expiring copy when 0', (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _ExpiryCardRepo(0);
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const CardDetailScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("Points don't expire while the card is active"),
        findsOneWidget,
      );
    });

    testWidgets('shows nothing when pointsExpiryMonths is null', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _ExpiryCardRepo(null);
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const CardDetailScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Points last'), findsNothing);
      expect(find.textContaining("Points don't expire"), findsNothing);
    });
  });
}
