import 'dart:async';

import 'package:clutch/ui/screens/home/home_screen.dart';
import 'package:clutch/ui/screens/spends/spends_screen.dart';
import 'package:clutch/ui/screens/spends/transactions_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _QuestionsTestRepo extends FakeClutchRepository {
  _QuestionsTestRepo({
    required List<PaymentQuestion> initialQuestions,
    this.customTransactions,
  }) : _current = List.of(initialQuestions),
       super(now: fixedTestNow);

  List<PaymentQuestion> _current;
  final List<Transaction>? customTransactions;
  final _controller = StreamController<List<PaymentQuestion>>.broadcast();
  final List<({String questionId, String choiceId})> answers = [];

  @override
  Stream<List<PaymentQuestion>> watchPaymentQuestions() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> answerPaymentQuestion(String questionId, String choiceId) async {
    answers.add((questionId: questionId, choiceId: choiceId));
    _current = [
      for (final q in _current)
        if (q.id != questionId) q,
    ];
    _controller.add(_current);
  }

  @override
  Stream<List<Transaction>> watchTransactions(TransactionQuery query) =>
      customTransactions != null
      ? Stream.value(customTransactions!)
      : super.watchTransactions(query);

  void dispose() => _controller.close();
}

void main() {
  group('Issue #46 — Check these payments (Home, Spends, Transactions)', () {
    testWidgets(
      'Home and Spends show Check these payments card, open sheet with 13-choice wrap, answer, and hide when empty',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final q1 = PaymentQuestion(
          id: 'q1',
          kind: PaymentQuestionKind.cardBill,
          text: 'Was the ₹18,450 debit from HDFC Savings your HDFC card bill?',
          choices: const [
            QuestionChoice(id: 'bill', label: 'Yes, card bill'),
            QuestionChoice(id: 'spend', label: 'No, regular spend'),
          ],
          transactionIds: const ['tx-bill'],
          at: fixedTestNow,
        );
        final q2 = PaymentQuestion(
          id: 'q2',
          kind: PaymentQuestionKind.whatIsPayee,
          text: 'What kind of spend is ACME PAY (₹1,200)?',
          choices: [
            for (var i = 1; i <= 13; i++)
              QuestionChoice(id: 'cat-$i', label: 'Category $i'),
          ],
          transactionIds: const ['tx-acme'],
          at: fixedTestNow,
        );
        final repo = _QuestionsTestRepo(initialQuestions: [q1, q2]);
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const HomeScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Check these payments (2)'), findsOneWidget);

        await tester.tap(find.text('Check these payments (2)'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Was the ₹18,450 debit from HDFC Savings your HDFC card bill?',
          ),
          findsOneWidget,
        );
        expect(find.text('Category 13'), findsOneWidget);

        // Answer first question.
        await tester.tap(find.text('Yes, card bill'));
        await tester.pumpAndSettle();
        expect(repo.answers, hasLength(1));
        expect(repo.answers.single.questionId, 'q1');
        expect(repo.answers.single.choiceId, 'bill');
        expect(find.text('Check these payments (1)'), findsWidgets);

        // Answer second (13-choice) question.
        await tester.ensureVisible(find.text('Category 13'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Category 13'));
        await tester.pumpAndSettle();
        expect(repo.answers, hasLength(2));
        expect(find.text('All caught up.'), findsOneWidget);

        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Check these payments'), findsNothing);

        // Verify SpendsScreen also hides the card when empty and shows when non-empty.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SpendsScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Check these payments'), findsNothing);

        final spendsRepo = _QuestionsTestRepo(initialQuestions: [q1]);
        addTearDown(spendsRepo.dispose);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          buildTestApp(repository: spendsRepo, child: const SpendsScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('Check these payments (1)'), findsOneWidget);
      },
    );

    testWidgets(
      'Transactions shows Needs a check badge, opens matching question on tap, and links Refund for in detail sheet',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final purchase = Transaction(
          id: 'tx-orig',
          at: DateTime(2026, 11, 20, 12, 0),
          amountPaise: rupees(4500),
          merchant: 'Amazon',
          category: SpendCategory.dining,
          methodId: 'c1',
          methodLabel: 'HDFC Millennia',
        );
        final refund = Transaction(
          id: 'tx-ref',
          at: DateTime(2026, 12, 2, 10, 0),
          amountPaise: rupees(4500),
          merchant: 'Amazon Refund',
          category: SpendCategory.dining,
          methodId: 'c1',
          methodLabel: 'HDFC Millennia',
          direction: TxnDirection.refund,
          refundOfId: 'tx-orig',
        );
        final doubtful = Transaction(
          id: 'tx-doubt',
          at: DateTime(2026, 12, 1, 9, 0),
          amountPaise: rupees(800),
          merchant: 'Mystery Co',
          category: SpendCategory.other,
          methodId: 'c1',
          methodLabel: 'HDFC Millennia',
          needsCheck: true,
        );
        final question = PaymentQuestion(
          id: 'q-doubt',
          kind: PaymentQuestionKind.refundOrNot,
          text: 'Was ₹800 from Mystery Co a refund?',
          choices: const [
            QuestionChoice(id: 'refund', label: 'Yes, refund'),
            QuestionChoice(id: 'income', label: 'Not a refund'),
          ],
          transactionIds: const ['tx-doubt'],
          at: fixedTestNow,
        );

        final repo = _QuestionsTestRepo(
          initialQuestions: [question],
          customTransactions: [refund, doubtful, purchase],
        );
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const TransactionsScreen()),
        );
        await tester.pumpAndSettle();

        // Badge appears only on the needsCheck row.
        expect(find.text('Needs a check'), findsOneWidget);

        // Tapping the doubtful row opens its matching PaymentQuestion sheet.
        await tester.tap(find.text('Mystery Co'));
        await tester.pumpAndSettle();
        expect(find.text('Was ₹800 from Mystery Co a refund?'), findsOneWidget);
        await tester.tap(find.text('Yes, refund'));
        await tester.pumpAndSettle();
        expect(repo.answers.single.questionId, 'q-doubt');
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // Tapping the refund row opens detail sheet with "Refund for: Amazon ...".
        await tester.tap(find.text('Amazon Refund'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Refund for: Amazon'), findsOneWidget);

        // Tapping the "Refund for:" link opens the linked purchase's detail sheet.
        await tester.tap(find.textContaining('Refund for: Amazon'));
        await tester.pumpAndSettle();
        expect(find.text('Amazon'), findsWidgets);
        expect(find.text('Save changes'), findsOneWidget);
      },
    );
  });
}
