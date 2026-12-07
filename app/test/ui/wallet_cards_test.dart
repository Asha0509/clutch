import 'package:clutch/ui/screens/cards/card_detail_screen.dart';
import 'package:clutch/ui/screens/cards/renewal_decision_screen.dart';
import 'package:clutch/ui/screens/wallet/add_account_sheet.dart';
import 'package:clutch/ui/screens/wallet/add_card_screen.dart';
import 'package:clutch/ui/screens/wallet/wallet_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _RecordingRepo extends FakeClutchRepository {
  _RecordingRepo() : super(now: fixedTestNow);

  UserCard? savedCard;
  BankAccount? savedAccount;
  String? removedAccountId;

  @override
  Future<List<CatalogueCardSummary>> searchCatalogue(String query) async {
    final base = await super.searchCatalogue(query);
    return [
      ...base,
      const CatalogueCardSummary(
        id: 'generic-bank-card',
        bank: 'Kotak',
        name: 'Zen',
        networks: [],
        annualFeePaise: 150000,
      ),
    ];
  }

  @override
  Future<void> saveCard(UserCard card) async {
    savedCard = card;
  }

  @override
  Future<void> saveAccount(BankAccount account) async {
    savedAccount = account;
  }

  @override
  Future<void> removeAccount(String accountId) async {
    removedAccountId = accountId;
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('AddCardScreen shows RuPay UPI toggle only for RuPay', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _RecordingRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: AddCardScreen(onSaved: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('HDFC Millennia'));
    await tester.pumpAndSettle();

    // Initially Mastercard -> no RuPay UPI toggle.
    expect(find.text('Linked to a UPI app?'), findsNothing);

    // Switch to RuPay -> toggle appears.
    await tester.tap(find.text('RuPay'));
    await tester.pumpAndSettle();
    expect(find.text('Linked to a UPI app?'), findsOneWidget);

    await tester.tap(find.text('Linked to a UPI app?'));
    await tester.enterText(find.byType(TextField), '9988');
    await tester.tap(find.text('Save HDFC Millennia'));
    await tester.pumpAndSettle();

    expect(repo.savedCard?.network, CardNetwork.rupay);
    expect(repo.savedCard?.upiLinked, isTrue);
    expect(repo.savedCard?.last4, '9988');
  });

  testWidgets(
    'AddCardScreen lets user pick network when catalogue list empty',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _RecordingRepo();
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: AddCardScreen(onSaved: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kotak Zen'));
      await tester.pumpAndSettle();

      expect(find.text('Card network'), findsOneWidget);
      expect(find.text('Visa'), findsOneWidget);
      expect(find.text('RuPay'), findsOneWidget);
      expect(find.text('Amex'), findsOneWidget);
    },
  );

  testWidgets('AddAccountSheet saves BankAccount via saveAccount', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    BankAccount? saved;
    await tester.pumpWidget(
      buildTestApp(
        child: Scaffold(
          body: AddAccountSheet(onSave: (acct) async => saved = acct),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save account'));
    await tester.pumpAndSettle();

    expect(saved?.bank, 'HDFC');
    expect(saved?.label, 'HDFC Savings');
    expect(saved?.upiEnabled, isTrue);
    expect(saved?.hasDebitCard, isTrue);
  });

  testWidgets('WalletScreen renders cards and bank accounts', (tester) async {
    await setViewport(tester, const Size(390, 844));
    String? navigated;
    await tester.pumpWidget(
      buildTestApp(child: WalletScreen(onNavigate: (loc) => navigated = loc)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Credit cards'), findsOneWidget);
    expect(find.text('HDFC Millennia · 4321'), findsOneWidget);
    expect(find.text('Debit cards & bank accounts'), findsOneWidget);

    await tester.tap(find.text('HDFC Millennia · 4321'));
    expect(navigated, '/cards/c1');
  });

  testWidgets('CardDetailScreen renders milestones, caps, and renewal link', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    String? navigated;
    await tester.pumpWidget(
      buildTestApp(
        child: CardDetailScreen(
          cardId: 'c1',
          onNavigate: (loc) => navigated = loc,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Milestones'), findsOneWidget);
    expect(find.text('Reward caps'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Annual fee & renewal decision'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Annual fee & renewal decision'));
    expect(navigated, '/cards/c1/renewal');
  });

  testWidgets('RenewalDecisionScreen renders options and waiver progress', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(child: const RenewalDecisionScreen(cardId: 'c1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Renewal decision'), findsOneWidget);
    expect(find.text('HDFC Millennia · 4321'), findsOneWidget);
    expect(find.text('Options before renewal'), findsOneWidget);
  });

  testWidgets('AddCardScreen saves switched-off card conditions', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _RecordingRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: AddCardScreen(onSaved: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'amazon');
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICICI Amazon Pay'));
    await tester.pumpAndSettle();

    expect(find.text("I'm an Amazon Prime member"), findsOneWidget);
    await tester.tap(find.text("I'm an Amazon Prime member"));
    await tester.enterText(find.byType(TextField), '6612');
    await tester.tap(find.text('Save ICICI Amazon Pay'));
    await tester.pumpAndSettle();

    expect(repo.savedCard?.conditionsOff, {'amazon_prime'});
  });

  testWidgets(
    'CardDetailScreen shows condition switch and payment-count milestone',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(child: const CardDetailScreen(cardId: 'c4')),
      );
      await tester.pumpAndSettle();

      expect(find.text("I'm an Amazon Prime member"), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('2 of 4 payments of ₹1,500+'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('2 of 4 payments of ₹1,500+'), findsOneWidget);
    },
  );

  testWidgets(
    'AddCardScreen blocks duplicate same-bank last4 and confirms dummy digits',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _RecordingRepo();
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: AddCardScreen(onSaved: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();

      // HDFC 4321 already exists in FakeClutchRepository.
      await tester.enterText(find.byType(TextField), '4321');
      await tester.tap(find.text('Save HDFC Millennia'));
      await tester.pumpAndSettle();
      expect(
        find.text('A HDFC card ending in 4321 is already in your wallet.'),
        findsOneWidget,
      );
      expect(repo.savedCard, isNull);

      // Placeholder digits require a second confirmation tap.
      await tester.enterText(find.byType(TextField), '1234');
      await tester.tap(find.text('Save HDFC Millennia'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Are you sure your card ends in 1234? Tap Save again to confirm.',
        ),
        findsOneWidget,
      );
      expect(repo.savedCard, isNull);

      await tester.tap(find.text('Save HDFC Millennia'));
      await tester.pumpAndSettle();
      expect(repo.savedCard?.last4, '1234');
    },
  );

  testWidgets('CardDetailScreen opens edit sheet and saves changes', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _RecordingRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit card'));
    await tester.pumpAndSettle();

    expect(find.text('Edit card'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repo.savedCard?.id, 'c1');
  });

  testWidgets('WalletScreen opens account edit sheet and removes account', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    final repo = _RecordingRepo();
    await tester.pumpWidget(
      buildTestApp(
        repository: repo,
        child: WalletScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('HDFC Savings'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('HDFC Savings'));
    await tester.pumpAndSettle();

    expect(find.text('Edit bank account'), findsOneWidget);
    await tester.tap(find.text('Remove account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(repo.removedAccountId, 'b1');
  });

  for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('WalletScreen golden 390x844_${mode.name}', tags: ['golden'], (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          themeMode: mode,
          child: WalletScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/wallet_390x844_${mode.name}.png'),
      );
    });

    testWidgets(
      'CardDetailScreen golden 390x844_${mode.name}',
      tags: ['golden'],
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(
          buildTestApp(
            themeMode: mode,
            child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/card_detail_390x844_${mode.name}.png'),
        );
      },
    );
  }
}
