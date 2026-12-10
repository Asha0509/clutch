import 'dart:async';

import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/settings/statement_import_sheet.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _ImportFeedbackRepo extends FakeClutchRepository {
  _ImportFeedbackRepo({
    this.customCards,
    this.customAccounts,
    this.customProgress,
  }) : super(now: fixedTestNow);

  final List<UserCard>? customCards;
  final List<BankAccount>? customAccounts;
  final ImportProgress? customProgress;

  Completer<List<StatementImport>>? pendingPick;
  Completer<List<StatementImport>>? pendingAnswerAccount;
  List<StatementImport> nextBatch = const [];
  final List<({String id, String accountId})> accountAnswers = [];

  @override
  Stream<List<UserCard>> watchCards() =>
      customCards != null ? Stream.value(customCards!) : super.watchCards();

  @override
  Stream<List<BankAccount>> watchAccounts() => customAccounts != null
      ? Stream.value(customAccounts!)
      : super.watchAccounts();

  @override
  Future<List<StatementImport>> pickStatements() async {
    final p = pendingPick;
    if (p != null) return p.future;
    return nextBatch;
  }

  @override
  Future<List<StatementImport>> answerStatementAccount(
    String id,
    String accountId,
  ) async {
    accountAnswers.add((id: id, accountId: accountId));
    final p = pendingAnswerAccount;
    if (p != null) return p.future;
    return [
      for (final s in nextBatch)
        s.id == id
            ? StatementImport(
                id: s.id,
                number: s.number,
                accountId: accountId,
                added: 9,
              )
            : s,
    ];
  }

  @override
  Stream<ImportProgress> importSmsHistory({int days = 180}) =>
      customProgress != null
      ? Stream.value(customProgress!)
      : super.importSmsHistory(days: days);
}

void main() {
  group('Issue #45 — PDF statement progress, summary, accounts, View payments', () {
    testWidgets(
      'shows Reading your statement while picking/answering, picks bank account, shows summary, and opens Transactions',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final pickCompleter = Completer<List<StatementImport>>();
        final acctCompleter = Completer<List<StatementImport>>();
        final repo =
            _ImportFeedbackRepo(
                customAccounts: const [
                  BankAccount(
                    id: 'a-kotak',
                    bank: 'Kotak',
                    label: 'Kotak Savings',
                    accountLast4: '8821',
                  ),
                ],
              )
              ..pendingPick = pickCompleter
              ..pendingAnswerAccount = acctCompleter;

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: FilledButton(
                  onPressed: () => showBatchStatementImportSheet(context, ref),
                  child: const Text('Import PDF'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Import PDF'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose statement PDFs'));
        await tester.pump();

        expect(find.text('Reading your statement…'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        final initialBatch = const [
          StatementImport(id: 's1', number: 1, cardId: 'c1', added: 28),
          StatementImport(
            id: 's2',
            number: 2,
            problem: StatementProblem.whichCard,
          ),
        ];
        repo.nextBatch = initialBatch;
        pickCompleter.complete(initialBatch);
        await tester.pumpAndSettle();

        expect(find.text('1 statement read · 28 new payments'), findsOneWidget);
        expect(find.text('Which card or account is this for?'), findsOneWidget);
        expect(find.text('Kotak Savings · 8821'), findsOneWidget);

        // Tap bank account chip -> shows progress then calls answerStatementAccount.
        await tester.tap(find.text('Kotak Savings · 8821'));
        await tester.pump();
        expect(find.text('Reading your statement…'), findsOneWidget);
        expect(repo.accountAnswers, hasLength(1));
        expect(repo.accountAnswers.single.accountId, 'a-kotak');

        acctCompleter.complete(const [
          StatementImport(id: 's1', number: 1, cardId: 'c1', added: 28),
          StatementImport(id: 's2', number: 2, accountId: 'a-kotak', added: 9),
        ]);
        await tester.pumpAndSettle();

        expect(
          find.text('2 statements read · 37 new payments'),
          findsOneWidget,
        );
        expect(find.text('Kotak Savings · 9 new payments'), findsOneWidget);

        // View payments opens TransactionsScreen.
        await tester.tap(find.text('View payments'));
        await tester.pumpAndSettle();
        expect(find.text('Transactions'), findsOneWidget);
      },
    );

    testWidgets(
      'shows Nothing new summary when all statements add 0 and empty card/account message when none exist',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repoNothingNew = _ImportFeedbackRepo()
          ..nextBatch = const [
            StatementImport(id: 's1', number: 1, cardId: 'c1', added: 0),
          ];

        await tester.pumpWidget(
          buildTestApp(
            repository: repoNothingNew,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: FilledButton(
                  onPressed: () => showBatchStatementImportSheet(context, ref),
                  child: const Text('Open1'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open1'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose statement PDFs'));
        await tester.pumpAndSettle();

        expect(
          find.text('Nothing new: these payments were already in Clutch'),
          findsOneWidget,
        );

        // Empty cards & accounts -> shows "Add the card or bank account first."
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        final repoEmpty =
            _ImportFeedbackRepo(customCards: const [], customAccounts: const [])
              ..nextBatch = const [
                StatementImport(
                  id: 's-empty',
                  number: 1,
                  problem: StatementProblem.whichCard,
                ),
              ];

        await tester.pumpWidget(
          buildTestApp(
            repository: repoEmpty,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: FilledButton(
                  onPressed: () => showBatchStatementImportSheet(context, ref),
                  child: const Text('Open2'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open2'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose statement PDFs'));
        await tester.pumpAndSettle();

        expect(
          find.text('Add the card or bank account first.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Issue #45 — SMS import totalPayments in Settings & Onboarding', () {
    testWidgets(
      'Settings shows new + total and Up to date + total when 0 new',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repoNew = _ImportFeedbackRepo(
          customProgress: const ImportProgress(
            scanned: 120,
            total: 120,
            transactions: 12,
            cards: 3,
            done: true,
            totalPayments: 214,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(repository: repoNew, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Bank SMS import'),
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bank SMS import'));
        await tester.pumpAndSettle();

        expect(
          find.text('12 new · 214 payments from SMS in total'),
          findsOneWidget,
        );

        // 0 new -> Up to date · 214 payments from SMS.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        final repoUpToDate = _ImportFeedbackRepo(
          customProgress: const ImportProgress(
            scanned: 120,
            total: 120,
            transactions: 0,
            cards: 3,
            done: true,
            totalPayments: 214,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            repository: repoUpToDate,
            child: const OnboardingScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Set up automatically'));
        await tester.pumpAndSettle();

        expect(find.text('Up to date · 214 payments from SMS'), findsOneWidget);
      },
    );
  });
}
