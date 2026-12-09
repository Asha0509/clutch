import 'package:clutch/ui/screens/insights/new_cards_screen.dart';
import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/statement_import_sheet.dart';
import 'package:clutch/ui/screens/wallet/add_card_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _BatchStatementsRepo extends FakeClutchRepository {
  _BatchStatementsRepo({required this.initialBatch}) : super(now: fixedTestNow);

  final List<StatementImport> initialBatch;
  int closeCalls = 0;
  final List<({String id, String? cardId, String? password})> answers = [];
  late List<StatementImport> _current = [...initialBatch];

  @override
  Future<List<StatementImport>> pickStatements() async {
    _current = [...initialBatch];
    return List.unmodifiable(_current);
  }

  @override
  Future<List<StatementImport>> answerStatement(
    String id, {
    String? cardId,
    String? password,
  }) async {
    answers.add((id: id, cardId: cardId, password: password));
    if (password == 'open123') {
      // One password opens two password-locked statements at once.
      _current = [
        for (final s in _current)
          if (s.problem == StatementProblem.password)
            StatementImport(
              id: s.id,
              number: s.number,
              cardId: 'c1',
              added: s.number == 2 ? 14 : 0,
            )
          else
            s,
      ];
    } else if (cardId != null) {
      _current = [
        for (final s in _current)
          if (s.id == id)
            StatementImport(
              id: s.id,
              number: s.number,
              cardId: cardId,
              added: 7,
            )
          else
            s,
      ];
    }
    return List.unmodifiable(_current);
  }

  @override
  Future<void> closeStatements() async {
    closeCalls++;
  }
}

class _NewCardsRepo extends FakeClutchRepository {
  _NewCardsRepo(this._data) : super(now: fixedTestNow);

  final NewCards _data;

  @override
  Future<NewCards> newCards() async => _data;
}

class _SetupRepo extends FakeClutchRepository {
  _SetupRepo({required this.smsResult, required this.detected})
    : super(now: fixedTestNow);

  final SmsAccess smsResult;
  final List<DetectedMethod> detected;
  int smsRequests = 0;
  final List<String> dismissed = [];

  @override
  Future<SmsAccess> requestSmsAccess() async {
    smsRequests++;
    return smsResult;
  }

  @override
  Stream<ImportProgress> importSmsHistory({int days = 180}) => Stream.value(
    ImportProgress(
      scanned: 50,
      total: 50,
      transactions: detected.isEmpty ? 0 : 24,
      cards: detected.where((m) => m.kind == DetectedKind.card).length,
      done: true,
    ),
  );

  @override
  Stream<List<UserCard>> watchCards() =>
      detected.isEmpty ? Stream.value(const []) : super.watchCards();

  @override
  Stream<List<BankAccount>> watchAccounts() =>
      detected.isEmpty ? Stream.value(const []) : super.watchAccounts();

  @override
  Stream<List<DetectedMethod>> watchDetectedMethods() => Stream.value(detected);

  @override
  Future<void> dismissDetectedMethod(String id) async {
    dismissed.add(id);
  }
}

class _SheetOpener extends ConsumerWidget {
  const _SheetOpener();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => showBatchStatementImportSheet(context, ref),
          child: const Text('Open batch import'),
        ),
      ),
    );
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets(
    'Batch statement import handles all 4 results, multi-file password, card choice, empty pick, and closeStatements on every exit',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // 1. All 4 results + wrong password + password opening 2 files + card pick + Done.
      final repo = _BatchStatementsRepo(
        initialBatch: const [
          StatementImport(id: 's1', number: 1, cardId: 'c1', added: 14),
          StatementImport(
            id: 's2',
            number: 2,
            problem: StatementProblem.password,
          ),
          StatementImport(
            id: 's3',
            number: 3,
            problem: StatementProblem.password,
          ),
          StatementImport(
            id: 's4',
            number: 4,
            problem: StatementProblem.whichCard,
          ),
          StatementImport(
            id: 's5',
            number: 5,
            problem: StatementProblem.unreadable,
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const _SheetOpener()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open batch import'));
      await tester.pumpAndSettle();
      // No card or password fields before picking.
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Choose statement PDFs'));
      await tester.pumpAndSettle();

      expect(find.text('Statement 1'), findsOneWidget);
      expect(find.text('HDFC Millennia · 14 new payments'), findsOneWidget);
      expect(
        find.text('This PDF is locked: enter its password'),
        findsNWidgets(2),
      );
      expect(find.text('Which card or account is this for?'), findsOneWidget);
      expect(
        find.text(
          "Couldn't read this file. Settings → Share debug report helps us fix it.",
        ),
        findsOneWidget,
      );

      // Wrong password -> "That password didn't open it".
      await tester.enterText(find.byType(TextField).first, 'wrong');
      await tester.tap(find.text('Open').first);
      await tester.pumpAndSettle();
      expect(find.text("That password didn't open it"), findsOneWidget);

      // Right password -> opens BOTH Statement 2 (14 new payments) and Statement 3 (Nothing new).
      await tester.enterText(find.byType(TextField).first, 'open123');
      await tester.tap(find.text('Open').first);
      await tester.pumpAndSettle();
      expect(find.text('This PDF is locked: enter its password'), findsNothing);
      expect(find.text('HDFC Millennia · Nothing new'), findsOneWidget);

      // Choose card for Statement 4.
      await tester.tap(find.text('HDFC Millennia · 4321'));
      await tester.pumpAndSettle();
      expect(find.text('HDFC Millennia · 7 new payments'), findsOneWidget);

      // Exit via Done -> calls closeStatements().
      await tester.scrollUntilVisible(
        find.text('Done'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(repo.closeCalls, 1);

      // 2. Exit via Close icon -> also calls closeStatements().
      await tester.tap(find.text('Open batch import'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(repo.closeCalls, 2);

      // 3. Nothing picked (empty list) -> closes quietly and calls closeStatements().
      final emptyRepo = _BatchStatementsRepo(initialBatch: const []);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(repository: emptyRepo, child: const _SheetOpener()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open batch import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose statement PDFs'));
      await tester.pumpAndSettle();
      expect(find.text('Import statement PDFs'), findsNothing);
      expect(emptyRepo.closeCalls, 1);
    },
  );

  testWidgets(
    'NewCardsScreen covers fee card, free card, waived fee, too little history, and no better card',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // 1. Fee card, free card, and waived fee card.
      final cardsRepo = _NewCardsRepo(
        NewCards(
          daysKnown: 90,
          daysNeeded: 60,
          paymentsChecked: 42,
          cards: [
            NewCard(
              catalogueCardId: 'sbi-cashback',
              label: 'SBI Cashback',
              morePaisePerYear: rupees(2554),
              feePaisePerYear: rupees(1179),
              joiningFeePaise: rupees(1179),
              bestFor: const [SpendCategory.fashion, SpendCategory.electronics],
              sourceUrl: Uri.parse('https://sbicard.com/cashback'),
              checkedAt: DateTime(2026, 12, 5),
            ),
            NewCard(
              catalogueCardId: 'amazon-pay',
              label: 'ICICI Amazon Pay',
              morePaisePerYear: rupees(1800),
              feePaisePerYear: 0,
              feeWaived: false,
              bestFor: const [SpendCategory.grocery],
              sourceUrl: Uri.parse('https://icicibank.com/apay'),
              checkedAt: DateTime(2026, 12, 5),
            ),
            NewCard(
              catalogueCardId: 'axis-ace',
              label: 'Axis ACE',
              morePaisePerYear: rupees(1500),
              feePaisePerYear: 0,
              feeWaived: true,
              bestFor: const [SpendCategory.utilities],
              sourceUrl: Uri.parse('https://axisbank.com/ace'),
              checkedAt: DateTime(2026, 12, 5),
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        buildTestApp(repository: cardsRepo, child: const NewCardsScreen()),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          "From 42 payments in the last 90 days. Offers and joining gifts aren't counted.",
        ),
        findsOneWidget,
      );
      expect(find.text('About ₹1,375 more a year'), findsOneWidget);
      expect(find.text('Apply now'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('No yearly fee'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No yearly fee'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Fee waived at your spending'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Fee waived at your spending'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(
          'Clutch earns nothing if you take a card. The bank decides who gets one.',
        ),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Clutch earns nothing if you take a card. The bank decides who gets one.',
        ),
        findsOneWidget,
      );

      // 2. Too little history (< 60 days).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          repository: _NewCardsRepo(
            const NewCards(daysKnown: 20, daysNeeded: 60, paymentsChecked: 0),
          ),
          child: const NewCardsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Clutch needs about two months of payments'),
        findsOneWidget,
      );
      expect(find.text('20 of 60 days recorded'), findsOneWidget);

      // 3. Days enough, too few payments.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          repository: _NewCardsRepo(
            const NewCards(daysKnown: 75, daysNeeded: 60, paymentsChecked: 0),
          ),
          child: const NewCardsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clutch needs a few more payments'), findsOneWidget);

      // 4. Enough history, no better card.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          repository: _NewCardsRepo(
            const NewCards(daysKnown: 90, daysNeeded: 60, paymentsChecked: 40),
          ),
          child: const NewCardsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Your own cards are already good for how you spend.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Setup covers automatic with cards found + Not mine, nothing found, SMS refused, and billing days from SMS',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // 1. Automatic with cards found + Not mine.
      final foundRepo = _SetupRepo(
        smsResult: SmsAccess.granted,
        detected: [
          DetectedMethod(
            id: 'd1',
            bank: 'HDFC Bank',
            last4: '5521',
            kind: DetectedKind.card,
            transactionCount: 12,
            spendPaise: rupees(18000),
            lastSeen: fixedTestNow,
            billingDay: 18,
            dueDay: 6,
          ),
          DetectedMethod(
            id: 'd2',
            bank: 'Kotak Bank',
            last4: '0042',
            kind: DetectedKind.account,
            transactionCount: 5,
            spendPaise: rupees(4000),
            lastSeen: fixedTestNow,
          ),
        ],
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: foundRepo,
          child: OnboardingScreen(onFinish: () {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Set up automatically'), findsOneWidget);
      expect(find.text("I'll add my cards myself"), findsOneWidget);
      expect(
        find.text(
          'Clutch reads only bank messages, on this phone. Nothing is sent to us.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Set up automatically'));
      await tester.pumpAndSettle();
      expect(find.text('We found 1 card and 1 account'), findsOneWidget);
      expect(find.text('Add statement PDFs'), findsOneWidget);

      await tester.tap(find.text('Not mine').last);
      await tester.pumpAndSettle();
      expect(foundRepo.dismissed, ['d2']);

      // 2. Automatic with nothing found -> "No bank messages found".
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final noneRepo = _SetupRepo(
        smsResult: SmsAccess.granted,
        detected: const [],
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: noneRepo,
          child: OnboardingScreen(onFinish: () {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up automatically'));
      await tester.pumpAndSettle();
      expect(find.text('No bank messages found'), findsOneWidget);
      expect(find.text('Add cards by hand'), findsOneWidget);

      // 3. SMS refused -> lands on manual wallet path with no repeated asking.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final deniedRepo = _SetupRepo(
        smsResult: SmsAccess.denied,
        detected: const [],
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: deniedRepo,
          child: OnboardingScreen(onFinish: () {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up automatically'));
      await tester.pumpAndSettle();
      expect(deniedRepo.smsRequests, 1);
      expect(find.text('Add credit cards'), findsOneWidget);
      expect(find.text('Allow bank SMS'), findsNothing);

      // 4. AddCardScreen with billingDay/dueDay from SMS vs without.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(
          child: const AddCardScreen(
            initialLast4: '5521',
            initialBillingDay: 18,
            initialDueDay: 6,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Billing day: 18'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Billing day: 18'), findsOneWidget);
      expect(find.text('Due day: 6'), findsOneWidget);
      expect(find.text("From your bank's message"), findsNWidgets(2));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        buildTestApp(child: const AddCardScreen(initialLast4: '5521')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Billing day'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Billing day'), findsOneWidget);
      expect(find.text("From your bank's message"), findsNothing);
    },
  );
}
