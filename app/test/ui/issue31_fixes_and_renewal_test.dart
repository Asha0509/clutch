import 'dart:async';

import 'package:clutch/ui/components/components.dart';
import 'package:clutch/ui/screens/alerts/alerts_screen.dart';
import 'package:clutch/ui/screens/alerts/bank_change_screen.dart';
import 'package:clutch/ui/screens/cards/renewal_decision_screen.dart';
import 'package:clutch/ui/screens/insights/new_cards_screen.dart';
import 'package:clutch/ui/screens/spends/emis_screen.dart';
import 'package:clutch/ui/screens/spends/transactions_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _Issue31Repo extends FakeClutchRepository {
  _Issue31Repo({
    this.emisList = const [],
    this.txsList = const [],
    this.openLinkResult = true,
    this.adviceByCard = const {},
    this.returnNullAdvice = false,
    this.customAlerts,
  });

  List<Emi> emisList;
  final List<Transaction> txsList;
  final bool openLinkResult;
  final Map<String, RenewalAdvice?> adviceByCard;
  final bool returnNullAdvice;
  final List<ClutchAlert>? customAlerts;

  Emi? lastSavedEmi;
  final List<Uri> openedLinks = [];
  final List<(DateTime, DateTime)> spendsRangesRequested = [];
  Completer<SpendsSummary>? pendingSpendsCompleter;

  @override
  Stream<List<Emi>> watchEmis() => Stream.value(emisList);

  @override
  Future<void> saveEmi(Emi emi) async {
    lastSavedEmi = emi;
    emisList = [
      for (final e in emisList)
        if (e.id != emi.id) e,
      emi,
    ];
  }

  @override
  Stream<List<Transaction>> watchTransactions(TransactionQuery query) =>
      Stream.value(txsList);

  @override
  Stream<SpendsSummary> watchSpends(DateTime from, DateTime to) {
    spendsRangesRequested.add((from, to));
    final completer = pendingSpendsCompleter;
    if (completer != null) {
      return completer.future.asStream();
    }
    return Stream.value(
      SpendsSummary(from: from, to: to, totalPaise: rupees(10000)),
    );
  }

  @override
  Future<bool> openLink(Uri url) async {
    openedLinks.add(url);
    return openLinkResult;
  }

  @override
  Future<RenewalAdvice?> renewalAdvice(String cardId) async {
    if (returnNullAdvice) return null;
    if (adviceByCard.containsKey(cardId)) return adviceByCard[cardId];
    return super.renewalAdvice(cardId);
  }

  @override
  Stream<List<ClutchAlert>> watchAlerts() =>
      customAlerts != null ? Stream.value(customAlerts!) : super.watchAlerts();
}

void main() {
  group('Issue #31 Part 1 — EMI paise, fixed-month switch, openLink', () {
    testWidgets(
      'editing an EMI of 458333 paise and saving unchanged preserves paise',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue31Repo(
          emisList: [
            Emi(
              id: 'emi-paise',
              name: 'Laptop',
              instalmentPaise: 458333,
              instalments: 12,
              firstDueOn: DateTime(2026, 2, 5),
              pricePaise: 5499995,
              feesPaise: 23482,
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const EmisScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Laptop'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        expect(find.text('4583.33'), findsOneWidget);
        expect(find.text('54999.95'), findsOneWidget);
        expect(find.text('234.82'), findsOneWidget);

        await tester.ensureVisible(find.text('Save EMI'));
        await tester.tap(find.text('Save EMI'));
        await tester.pumpAndSettle();

        expect(repo.lastSavedEmi, isNotNull);
        expect(repo.lastSavedEmi!.instalmentPaise, 458333);
        expect(repo.lastSavedEmi!.pricePaise, 5499995);
        expect(repo.lastSavedEmi!.feesPaise, 23482);
      },
    );

    testWidgets('adding an EMI with decimal amounts converts without double', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo();

      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const EmisScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add EMI'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Name (e.g. iPhone, Bike loan)'),
        'Phone',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Monthly instalment (₹)'),
        '4583.33',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Number of instalments'),
        '6',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Price or loan amount (₹, optional)'),
        '27500.5',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Processing fees & GST (₹, optional)'),
        '199.05',
      );

      await tester.ensureVisible(find.text('Save EMI'));
      await tester.tap(find.text('Save EMI'));
      await tester.pumpAndSettle();

      expect(repo.lastSavedEmi, isNotNull);
      expect(repo.lastSavedEmi!.instalmentPaise, 458333);
      expect(repo.lastSavedEmi!.pricePaise, 2750050);
      expect(repo.lastSavedEmi!.feesPaise, 19905);
    });

    testWidgets(
      'Fixed every month switch reads tx.at month and awaits summary future',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final oldTx = Transaction(
          id: 'tx-jan',
          at: DateTime(2025, 1, 15, 10, 0),
          amountPaise: rupees(12000),
          merchant: 'Landlord',
          category: SpendCategory.utilities,
          methodId: 'c1',
        );
        final completer = Completer<SpendsSummary>();
        final repo = _Issue31Repo(txsList: [oldTx])
          ..pendingSpendsCompleter = completer;

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const TransactionsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Landlord'));
        await tester.pump();

        expect(
          repo.spendsRangesRequested,
          contains((DateTime(2025, 1, 1), DateTime(2025, 2, 1))),
        );
        expect(find.text('Fixed every month'), findsNothing);

        completer.complete(
          SpendsSummary(
            from: DateTime(2025, 1, 1),
            to: DateTime(2025, 2, 1),
            totalPaise: rupees(12000),
            fixedMerchants: const [
              MerchantTotal(
                merchant: 'Landlord',
                totalPaise: 1200000,
                count: 1,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fixed every month'), findsOneWidget);
        final switchTile = tester.widget<SwitchListTile>(
          find.ancestor(
            of: find.text('Fixed every month'),
            matching: find.byType(SwitchListTile),
          ),
        );
        expect(switchTile.value, isTrue);
      },
    );

    testWidgets(
      'openLink opens bank URL on BankChangeScreen and copies on false',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repoOk = _Issue31Repo(openLinkResult: true);

        await tester.pumpWidget(
          buildTestApp(
            repository: repoOk,
            child: const BankChangeScreen(changeId: 'bc-1'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text("Read it on the bank's site"),
          find.byType(ListView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text("Read it on the bank's site"));
        await tester.pumpAndSettle();

        expect(repoOk.openedLinks, hasLength(1));
        expect(find.textContaining('Copied link:'), findsNothing);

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

        final repoFail = _Issue31Repo(openLinkResult: false);
        await tester.pumpWidget(
          buildTestApp(repository: repoFail, child: const NewCardsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.text("Read it on the bank's site").first,
        );
        await tester.tap(find.text("Read it on the bank's site").first);
        await tester.pumpAndSettle();

        expect(repoFail.openedLinks, hasLength(1));
        expect(copiedText, repoFail.openedLinks.first.toString());
        expect(find.textContaining('Copied link:'), findsOneWidget);
      },
    );
  });

  group('Issue #31 Part 2 — RenewalDecisionScreen verdicts', () {
    testWidgets('null advice keeps fallback Options before renewal text', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo(returnNullAdvice: true);

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const RenewalDecisionScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Options before renewal'), findsOneWidget);
      expect(find.text('The working'), findsNothing);
    });

    testWidgets('free verdict hides zero lines except result', (tester) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo(
        adviceByCard: {
          'c1': RenewalAdvice(
            cardId: 'c1',
            verdict: RenewalVerdict.free,
            renewsOn: DateTime(2027, 1, 1),
            feePaise: 0,
            extraRewardsPaise: rupees(1500),
            milestonesPaise: 0,
            benefitsUsedPaise: 0,
            daysKnown: 120,
          ),
        },
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const RenewalDecisionScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No fee to pay this year'), findsOneWidget);
      expect(find.text('More rewards than your other cards'), findsOneWidget);
      expect(find.text('Milestones reached'), findsNothing);
      expect(find.text('Benefits you used'), findsNothing);
      expect(find.text('Fee with GST'), findsNothing);
      expect(find.text('Result'), findsOneWidget);
      expect(
        find.text(
          'An estimate from your payments. Benefits count only if you marked them as used.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('keep verdict shows all non-zero working lines', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo(
        adviceByCard: {
          'c1': RenewalAdvice(
            cardId: 'c1',
            verdict: RenewalVerdict.keep,
            renewsOn: DateTime(2027, 1, 1),
            feePaise: rupees(1180),
            extraRewardsPaise: rupees(2100),
            milestonesPaise: rupees(1000),
            benefitsUsedPaise: rupees(400),
            daysKnown: 180,
          ),
        },
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const RenewalDecisionScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Worth keeping'), findsOneWidget);
      expect(find.text('More rewards than your other cards'), findsOneWidget);
      expect(find.text('Milestones reached'), findsOneWidget);
      expect(find.text('Benefits you used'), findsOneWidget);
      expect(find.text('Fee with GST'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);
    });

    testWidgets('reachWaiver verdict shows leftToWaivePaise and caution', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo(
        adviceByCard: {
          'c1': RenewalAdvice(
            cardId: 'c1',
            verdict: RenewalVerdict.reachWaiver,
            renewsOn: DateTime(2027, 1, 1),
            feePaise: rupees(1180),
            extraRewardsPaise: rupees(640),
            leftToWaivePaise: rupees(14500),
            daysKnown: 180,
          ),
        },
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const RenewalDecisionScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Spend ₹14,500 more to waive the fee'), findsOneWidget);
      expect(find.text('Only if you would spend it anyway'), findsOneWidget);
    });

    testWidgets('askOrClose verdict shows waiver/close advice and points tip', (
      tester,
    ) async {
      await setViewport(tester, const Size(390, 844));
      final repo = _Issue31Repo(
        adviceByCard: {
          'c1': RenewalAdvice(
            cardId: 'c1',
            verdict: RenewalVerdict.askOrClose,
            renewsOn: DateTime(2027, 1, 1),
            feePaise: rupees(5900),
            extraRewardsPaise: rupees(1200),
            daysKnown: 180,
          ),
        },
      );

      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: const RenewalDecisionScreen(cardId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Ask the bank to waive the fee, or close it'),
        findsOneWidget,
      );
      expect(find.text('Redeem your points first'), findsOneWidget);
    });

    testWidgets(
      'tooEarly verdict shows daysKnown of daysNeeded and no amounts',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue31Repo(
          adviceByCard: {
            'c1': RenewalAdvice(
              cardId: 'c1',
              verdict: RenewalVerdict.tooEarly,
              renewsOn: DateTime(2027, 1, 1),
              feePaise: rupees(1180),
              extraRewardsPaise: rupees(300),
              daysKnown: 24,
              daysNeeded: 60,
            ),
          },
        );

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: const RenewalDecisionScreen(cardId: 'c1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Clutch needs about two months of payments'),
          findsOneWidget,
        );
        expect(find.text('24 of 60 days'), findsOneWidget);
        expect(find.text('The working'), findsNothing);
        expect(find.text('Result'), findsNothing);
        expect(find.textContaining('₹1,180'), findsNothing);
      },
    );
  });

  group('Issue #31 Part 3 — Alerts Use it soon & severity', () {
    testWidgets(
      'pointsExpiring uses Use it soon filter and attention severity',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final alerts = [
          ClutchAlert(
            id: 'a-lounge',
            kind: AlertKind.pointsExpiring,
            title: '2 lounge visits reset this quarter',
            body: 'Use before 31 Mar.',
            actionLabel: 'View card',
            deepLink: '/cards/c1',
            createdAt: DateTime(2026, 3, 10),
          ),
          ClutchAlert(
            id: 'a-due',
            kind: AlertKind.dueDate,
            title: 'Bill due in 3 days',
            body: 'HDFC Millennia',
            actionLabel: 'View card',
            deepLink: '/cards/c1',
            createdAt: DateTime(2026, 3, 10),
          ),
        ];
        final repo = _Issue31Repo(customAlerts: alerts);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const AlertsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Use it soon'), findsOneWidget);
        expect(find.text('Points'), findsNothing);

        final alertRows = tester
            .widgetList<AlertRow>(find.byType(AlertRow))
            .toList();
        final loungeRow = alertRows.firstWhere(
          (r) => r.title == '2 lounge visits reset this quarter',
        );
        expect(loungeRow.severity, AlertSeverity.attention);
      },
    );
  });
}
