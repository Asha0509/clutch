import 'dart:async';

import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/settings/statement_import_sheet.dart';
import 'package:clutch/ui/screens/wallet/wallet_screen.dart';
import 'package:clutch/ui/theme/clutch_theme.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _Issue32Repo extends FakeClutchRepository {
  _Issue32Repo({
    this.cardsList,
    this.accountsList,
    this.failSmsImport = false,
    this.failPickStatements = false,
    this.failAnswerStatement = false,
    this.customStatements,
  }) : super(now: fixedTestNow);

  final List<UserCard>? cardsList;
  final List<BankAccount>? accountsList;
  final bool failSmsImport;
  final bool failPickStatements;
  final bool failAnswerStatement;
  final List<StatementImport>? customStatements;

  final StreamController<List<DetectedMethod>> detectedController =
      StreamController<List<DetectedMethod>>.broadcast();
  List<DetectedMethod> currentDetected = const [];
  int pickStatementsCalls = 0;

  void emitDetected(List<DetectedMethod> next) {
    currentDetected = next;
    detectedController.add(next);
  }

  @override
  Stream<List<UserCard>> watchCards() =>
      cardsList != null ? Stream.value(cardsList!) : super.watchCards();

  @override
  Stream<List<BankAccount>> watchAccounts() => accountsList != null
      ? Stream.value(accountsList!)
      : super.watchAccounts();

  @override
  Stream<List<DetectedMethod>> watchDetectedMethods() async* {
    yield currentDetected;
    yield* detectedController.stream;
  }

  @override
  Future<SmsAccess> requestSmsAccess() async => SmsAccess.granted;

  @override
  Stream<ImportProgress> importSmsHistory({int days = 180}) {
    if (failSmsImport) {
      return Stream<ImportProgress>.error(Exception('SMS read failed'));
    }
    return Stream.value(
      const ImportProgress(
        scanned: 50,
        total: 50,
        transactions: 12,
        cards: 4,
        done: true,
      ),
    );
  }

  @override
  Future<List<StatementImport>> pickStatements() async {
    pickStatementsCalls++;
    if (failPickStatements) throw Exception('PDF read failed');
    return customStatements ??
        const [StatementImport(id: 's1', number: 1, cardId: 'c1', added: 5)];
  }

  @override
  Future<List<StatementImport>> answerStatement(
    String id, {
    String? cardId,
    String? password,
  }) async {
    if (failAnswerStatement) throw Exception('Answer failed');
    return super.answerStatement(id, cardId: cardId, password: password);
  }

  void dispose() {
    detectedController.close();
  }
}

void main() {
  group('Issue #32 — Onboarding SMS success, failures, wording', () {
    testWidgets(
      'all found cards added shows All set summary, never No bank messages found, keeps Add statement PDFs',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final fourCards = [
          for (var i = 1; i <= 4; i++)
            UserCard(
              id: 'c$i',
              catalogueCardId: 'hdfc-millennia',
              bank: 'HDFC',
              name: 'Card $i',
              last4: '100$i',
              network: CardNetwork.visa,
              billingDay: 10,
              dueDay: 28,
              anniversaryMonth: 3,
              isDefault: i == 1,
            ),
        ];
        final oneAccount = [
          const BankAccount(
            id: 'a1',
            bank: 'HDFC Bank',
            label: 'HDFC Savings',
            isDefault: true,
          ),
        ];
        final repo = _Issue32Repo(
          cardsList: fourCards,
          accountsList: oneAccount,
        );
        repo.currentDetected = [
          DetectedMethod(
            id: 'd1',
            bank: 'HDFC',
            last4: '1001',
            kind: DetectedKind.card,
            transactionCount: 5,
            spendPaise: rupees(5000),
            lastSeen: fixedTestNow,
          ),
        ];
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const OnboardingScreen()),
        );
        await tester.pumpAndSettle();

        // Skip intro carousel to choice step.
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Set up automatically'));
        await tester.pumpAndSettle();

        expect(find.text('We found 1 card'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('Add statement PDFs'),
          find.byType(ListView),
          const Offset(0, -200),
        );
        expect(find.text('Add statement PDFs'), findsOneWidget);

        // Now all detected items are handled (detected becomes empty).
        repo.emitDetected(const []);
        await tester.pumpAndSettle();

        expect(find.text('No bank messages found'), findsNothing);
        expect(
          find.text('All set: 4 cards and 1 account added'),
          findsOneWidget,
        );
        expect(find.text('Add statement PDFs'), findsOneWidget);
      },
    );

    testWidgets(
      'failed importSmsHistory stops progress bar and offers Try again and manual setup',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue32Repo(failSmsImport: true);
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const OnboardingScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Set up automatically'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't read your messages"), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Add cards by hand'), findsOneWidget);
      },
    );

    testWidgets('second intro page does not promise expiring points', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(buildTestApp(child: const OnboardingScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Catch slow leaks early.'), findsOneWidget);
      expect(find.textContaining('expiring points'), findsNothing);
    });
  });

  group('Issue #32 — Shared PDF auto-start & statement errors', () {
    testWidgets(
      'Settings opened with ?statement=shared starts reading immediately and only once; also when already open',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue32Repo();
        addTearDown(repo.dispose);

        final router = GoRouter(
          initialLocation: '/settings?statement=shared',
          routes: [
            GoRoute(
              path: '/settings',
              builder: (_, _) => const SettingsScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clutchRepositoryProvider.overrideWithValue(repo),
              clockProvider.overrideWithValue(() => fixedTestNow),
              isLiteBuildProvider.overrideWith((_) async => false),
            ],
            child: MaterialApp.router(
              theme: ClutchTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Started straight away without showing "Choose statement PDFs".
        expect(repo.pickStatementsCalls, 1);
        expect(find.text('Choose statement PDFs'), findsNothing);
        expect(find.text('Statement 1'), findsOneWidget);

        // Closing the sheet clears the query param and does not re-trigger.
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(repo.pickStatementsCalls, 1);

        // Sharing again while Settings is already open triggers a second time.
        router.go('/settings?statement=shared');
        await tester.pumpAndSettle();
        expect(repo.pickStatementsCalls, 2);
        expect(find.text('Statement 1'), findsOneWidget);
      },
    );

    testWidgets(
      'pickStatements and answerStatement errors stop loading and show error message',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repoPickFail = _Issue32Repo(failPickStatements: true);
        addTearDown(repoPickFail.dispose);

        await tester.pumpWidget(
          buildTestApp(
            repository: repoPickFail,
            child: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: FilledButton(
                  onPressed: () => showBatchStatementImportSheet(context, ref),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose statement PDFs'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't read these files"), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Choose statement PDFs'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        // Also test answerStatement throwing.
        final repoAnsFail = _Issue32Repo(
          failAnswerStatement: true,
          customStatements: const [
            StatementImport(
              id: 's-pw',
              number: 1,
              problem: StatementProblem.password,
            ),
          ],
        );
        addTearDown(repoAnsFail.dispose);

        await tester.pumpWidget(
          buildTestApp(
            repository: repoAnsFail,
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

        await tester.enterText(find.byType(TextField), 'secret');
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't read these files"), findsOneWidget);
      },
    );
  });

  group('Issue #32 — People without a credit card (account-only)', () {
    testWidgets(
      'WalletScreen shows account first then one-line credit card hint',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue32Repo(
          cardsList: const [],
          accountsList: const [
            BankAccount(
              id: 'a1',
              bank: 'HDFC Bank',
              label: 'HDFC Savings',
              isDefault: true,
            ),
          ],
        );
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const WalletScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('HDFC Savings'), findsOneWidget);
        expect(find.text('Add a credit card when you get one'), findsOneWidget);
        expect(find.text('Add your first card'), findsNothing);

        final accountY = tester.getTopLeft(find.text('HDFC Savings')).dy;
        final hintY = tester
            .getTopLeft(find.text('Add a credit card when you get one'))
            .dy;
        expect(accountY, lessThan(hintY));
      },
    );

    testWidgets(
      'Onboarding manual step says cards and accounts and omits Cards from skipped when account added',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue32Repo(
          cardsList: const [],
          accountsList: const [
            BankAccount(
              id: 'a1',
              bank: 'HDFC Bank',
              label: 'HDFC Savings',
              isDefault: true,
            ),
          ],
        );
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const OnboardingScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        await tester.tap(find.text("I'll add my cards myself"));
        await tester.pumpAndSettle();

        expect(
          find.text('Which cards and accounts do you use?'),
          findsOneWidget,
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(
          find.text('Cards — add anytime in the Cards tab.'),
          findsNothing,
        );
      },
    );
  });
}
