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
  _RecordingRepo({this.overrideDetail}) : super(now: fixedTestNow);

  final CardDetail? overrideDetail;
  UserCard? savedCard;
  BankAccount? savedAccount;
  String? removedAccountId;

  @override
  Stream<CardDetail> watchCardDetail(String cardId) => overrideDetail != null
      ? Stream.value(overrideDetail!)
      : super.watchCardDetail(cardId);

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

class _AccuracyOverrideRepo extends FakeClutchRepository {
  _AccuracyOverrideRepo(this._accuracy) : super(now: fixedTestNow);

  final PointsAccuracy? _accuracy;

  @override
  Stream<CardDetail> watchCardDetail(String cardId) => super
      .watchCardDetail(cardId)
      .map(
        (d) => CardDetail(
          card: d.card,
          spentThisCyclePaise: d.spentThisCyclePaise,
          cycleStart: d.cycleStart,
          cycleEnd: d.cycleEnd,
          nextDueDate: d.nextDueDate,
          duePaise: d.duePaise,
          statements: d.statements,
          milestones: d.milestones,
          caps: d.caps,
          estimatedPoints: d.estimatedPoints,
          statementPoints: d.statementPoints,
          pointsValuePaise: d.pointsValuePaise,
          benefits: d.benefits,
          feeDueOn: d.feeDueOn,
          annualFeePaise: d.annualFeePaise,
          changes: d.changes,
          rulesKnown: d.rulesKnown,
          accuracy: _accuracy,
        ),
      );
}

class _SpentTrackingRepo extends FakeClutchRepository {
  _SpentTrackingRepo({this.returnPeriodsForNewCards = false})
    : super(now: fixedTestNow);

  final bool returnPeriodsForNewCards;
  final List<({String cardId, MilestonePeriod period, int? amountPaise})>
  writes = [];

  @override
  Future<List<SpendPeriod>> spendPeriods(String cardId) async {
    if (returnPeriodsForNewCards) {
      return super.spendPeriods('c1');
    }
    return super.spendPeriods(cardId);
  }

  @override
  Future<void> setSpentSoFar(
    String cardId,
    MilestonePeriod period,
    int? amountPaise,
  ) async {
    writes.add((cardId: cardId, period: period, amountPaise: amountPaise));
    await super.setSpentSoFar(cardId, period, amountPaise);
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

    await tester.enterText(
      find.widgetWithText(TextField, 'Account last 4 digits'),
      '1234',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Debit card last 4 digits'),
      '5678',
    );
    await tester.ensureVisible(find.text('Save account'));
    await tester.tap(find.text('Save account'));
    await tester.pumpAndSettle();

    expect(saved?.bank, 'HDFC');
    expect(saved?.label, 'HDFC Savings');
    expect(saved?.accountLast4, '1234');
    expect(saved?.debitLast4, '5678');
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
    await tester.scrollUntilVisible(
      find.text('Reward caps'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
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
    expect(find.textContaining('HDFC Millennia · 4321'), findsOneWidget);
    expect(find.text('Spend ₹14,500 more to waive the fee'), findsOneWidget);
    expect(find.text('Only if you would spend it anyway'), findsOneWidget);
    expect(find.text('The working'), findsOneWidget);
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

  testWidgets(
    'CardDetailScreen shows Accuracy section with cycles and footnote',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accuracy'), findsOneWidget);
      expect(
        find.text("Clutch's estimate was 2.8% off your statements"),
        findsOneWidget,
      );
      expect(
        find.textContaining('predicted 412 · statement 400'),
        findsOneWidget,
      );
      expect(
        find.textContaining('predicted 268 · statement 275'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Based on the change in your statement points balance.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'CardDetailScreen hides Accuracy when null and handles exact or null errorBp',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // Cashback / second fake card has accuracy == null.
      await tester.pumpWidget(
        buildTestApp(
          child: CardDetailScreen(cardId: 'c2', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accuracy'), findsNothing);

      // errorBp == 0 shows exact-match headline.
      final exactRepo = _AccuracyOverrideRepo(
        PointsAccuracy(
          cardId: 'c1',
          cycles: [
            AccuracyCycle(
              from: DateTime(2026, 10, 18),
              to: DateTime(2026, 11, 18),
              predictedPoints: 400,
              statementPoints: 400,
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: exactRepo,
          child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Clutch matched your statements exactly'),
        findsOneWidget,
      );

      // errorBp == null shows cycle rows without a percentage headline.
      final noPctRepo = _AccuracyOverrideRepo(
        PointsAccuracy(
          cardId: 'c1',
          cycles: [
            AccuracyCycle(
              from: DateTime(2026, 10, 18),
              to: DateTime(2026, 11, 18),
              predictedPoints: 0,
              statementPoints: 0,
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          repository: noPctRepo,
          child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accuracy'), findsOneWidget);
      expect(find.textContaining('off your statements'), findsNothing);
      expect(find.textContaining('matched your statements'), findsNothing);
      expect(find.textContaining('predicted 0 · statement 0'), findsOneWidget);
    },
  );

  testWidgets(
    'Spent so far: hidden when empty, Skip saves nothing, saves only changed periods, and clears',
    (tester) async {
      await setViewport(tester, const Size(390, 844));

      // Hidden when empty on CardDetailScreen (c2 has no spend periods).
      await tester.pumpWidget(
        buildTestApp(
          child: CardDetailScreen(cardId: 'c2', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Update spent so far'), findsNothing);

      // Shown after adding a card when spendPeriods is non-empty; Skip saves nothing.
      final addRepo = _SpentTrackingRepo(returnPeriodsForNewCards: true);
      UserCard? savedCard;
      await tester.pumpWidget(
        buildTestApp(
          repository: addRepo,
          child: AddCardScreen(onSaved: (c) => savedCard = c),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('HDFC Millennia'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '9876');
      await tester.tap(find.text('Save HDFC Millennia'));
      await tester.pumpAndSettle();

      expect(find.text('Spent so far'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(savedCard?.last4, '9876');
      expect(addRepo.writes, isEmpty);

      // CardDetailScreen for c1 shows "Update spent so far".
      final detailRepo = _SpentTrackingRepo();
      await tester.pumpWidget(
        buildTestApp(
          repository: detailRepo,
          child: CardDetailScreen(cardId: 'c1', onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Update spent so far'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Update spent so far'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update spent so far'));
      await tester.pumpAndSettle();

      // Quarter is prefilled (> 0), feeYear is empty (spentPaise == 0).
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      expect(
        tester.widget<TextField>(fields.at(0)).controller!.text,
        isNotEmpty,
      );
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, isEmpty);
      expect(
        find.text('Counts towards: ₹1,000 annual fee waived'),
        findsOneWidget,
      );

      // Change only the second field (feeYear) -> unchanged quarter is NOT saved.
      await tester.enterText(fields.at(1), '120000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(detailRepo.writes, hasLength(1));
      expect(detailRepo.writes.single.cardId, 'c1');
      expect(detailRepo.writes.single.period, MilestonePeriod.feeYear);
      expect(detailRepo.writes.single.amountPaise, 12000000);

      // Re-open -> shows "You entered this on ..." + Clear; clearing saves null.
      await tester.ensureVisible(find.text('Update spent so far'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update spent so far'));
      await tester.pumpAndSettle();

      expect(find.textContaining('You entered this on'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(detailRepo.writes, hasLength(2));
      expect(detailRepo.writes.last.period, MilestonePeriod.feeYear);
      expect(detailRepo.writes.last.amountPaise, isNull);
    },
  );

  testWidgets(
    'CardDetailScreen edit sheet preserves billing/due days 29-31 without clamping to 28 (issue #39)',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final card3031 = const UserCard(
        id: 'c-end',
        catalogueCardId: 'hdfc-millennia',
        bank: 'HDFC',
        name: 'Millennia',
        last4: '9988',
        network: CardNetwork.visa,
        billingDay: 30,
        dueDay: 31,
        anniversaryMonth: 3,
      );
      final repo = _RecordingRepo(
        overrideDetail: CardDetail(
          card: card3031,
          spentThisCyclePaise: rupees(5000),
          cycleStart: DateTime(2026, 11, 30),
          cycleEnd: DateTime(2026, 12, 30),
          nextDueDate: DateTime(2026, 12, 31),
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const CardDetailScreen(cardId: 'c-end'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Edit card'));
      await tester.pumpAndSettle();

      expect(find.text('30'), findsOneWidget);
      expect(find.text('31'), findsOneWidget);

      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(repo.savedCard, isNotNull);
      expect(repo.savedCard!.billingDay, 30);
      expect(repo.savedCard!.dueDay, 31);
    },
  );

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
