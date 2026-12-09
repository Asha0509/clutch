import 'package:clutch/ui/screens/cards/card_detail_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch/ui/screens/wallet/add_account_sheet.dart';
import 'package:clutch/ui/screens/wallet/add_card_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _Issue40To42Repo extends FakeClutchRepository {
  _Issue40To42Repo({this.detailOverride}) : super(now: fixedTestNow);

  final CardDetail? detailOverride;
  bool _screenshots = false;
  final List<bool> screenshotToggles = [];

  @override
  Future<List<CatalogueCardSummary>> searchCatalogue(String query) async {
    return const [
      CatalogueCardSummary(
        id: 'icici-amazonpay',
        bank: 'ICICI',
        name: 'Amazon Pay',
        networks: [CardNetwork.visa],
        annualFeePaise: 0,
        asksRenewalMonth: false,
      ),
      CatalogueCardSummary(
        id: 'indusind-legend',
        bank: 'IndusInd',
        name: 'Legend',
        networks: [CardNetwork.visa],
        annualFeePaise: 0,
        asksRenewalMonth: true,
      ),
      CatalogueCardSummary(
        id: 'hdfc-millennia',
        bank: 'HDFC',
        name: 'Millennia',
        networks: [CardNetwork.visa],
        annualFeePaise: 100000,
        asksRenewalMonth: true,
      ),
    ];
  }

  @override
  Stream<CardDetail> watchCardDetail(String cardId) => detailOverride != null
      ? Stream.value(detailOverride!)
      : super.watchCardDetail(cardId);

  @override
  Future<bool> screenshotsAllowed() async => _screenshots;

  @override
  Future<void> setScreenshotsAllowed(bool allowed) async {
    _screenshots = allowed;
    screenshotToggles.add(allowed);
  }

  @override
  Future<void> deleteAllData() async {
    _screenshots = false;
  }
}

void main() {
  group('Issue #40 — Lifetime-free cards hide renewal month', () {
    testWidgets(
      'AddCardScreen hides Renewal month when asksRenewalMonth is false and labels Month you got the card for 0-fee milestone cards',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue40To42Repo();

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: AddCardScreen(onSaved: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        // Pick lifetime-free card with asksRenewalMonth = false.
        await tester.tap(find.text('ICICI Amazon Pay'));
        await tester.pumpAndSettle();
        expect(find.text('Renewal month'), findsNothing);
        expect(find.text('Month you got the card'), findsNothing);

        // Switch to 0-fee card with asksRenewalMonth = true (IndusInd Legend type).
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: AddCardScreen(onSaved: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('IndusInd Legend'));
        await tester.pumpAndSettle();
        expect(find.text('Month you got the card'), findsOneWidget);
        expect(find.text('Renewal month'), findsNothing);
      },
    );

    testWidgets(
      'CardDetailScreen edit sheet hides Renewal month when asksRenewalMonth is false',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue40To42Repo(
          detailOverride: CardDetail(
            card: const UserCard(
              id: 'c-ltf',
              catalogueCardId: 'icici-amazonpay',
              bank: 'ICICI',
              name: 'Amazon Pay',
              last4: '5512',
              network: CardNetwork.visa,
              billingDay: 12,
              dueDay: 2,
              anniversaryMonth: 1,
            ),
            spentThisCyclePaise: rupees(4000),
            cycleStart: DateTime(2026, 11, 12),
            cycleEnd: DateTime(2026, 12, 11),
            nextDueDate: DateTime(2027, 1, 2),
            annualFeePaise: 0,
            feeDueOn: null,
            asksRenewalMonth: false,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: const CardDetailScreen(cardId: 'c-ltf'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Edit card'));
        await tester.pumpAndSettle();
        expect(find.text('Renewal month'), findsNothing);
        expect(find.text('Month you got the card'), findsNothing);
      },
    );
  });

  group('Issue #41 — Settings Allow screenshots switch', () {
    testWidgets(
      'Allow screenshots defaults off, toggles via repository, and Share debug report hints it',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _Issue40To42Repo();

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Allow screenshots'),
          find.byType(ListView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();

        expect(find.text('Allow screenshots'), findsOneWidget);
        expect(
          find.textContaining(
            'Off hides Clutch from screenshots and the recent-apps screen',
          ),
          findsOneWidget,
        );

        final toggle = tester.widget<SwitchListTile>(
          find.ancestor(
            of: find.text('Allow screenshots'),
            matching: find.byType(SwitchListTile),
          ),
        );
        expect(toggle.value, isFalse);

        await tester.tap(find.text('Allow screenshots'));
        await tester.pumpAndSettle();
        expect(repo.screenshotToggles, [true]);

        await tester.dragUntilVisible(
          find.text('Share debug report'),
          find.byType(ListView),
          const Offset(0, -250),
        );
        expect(
          find.textContaining(
            'Screenshots help: turn on Allow screenshots first.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('Issue #42 — Bank account last 4 digits required', () {
    testWidgets(
      'requires 4 account digits and 4 debit digits only when Has debit card is on',
      (tester) async {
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

        expect(find.text('Account last 4 digits'), findsOneWidget);
        expect(find.text('Account last 4 digits (optional)'), findsNothing);
        expect(find.text('Debit card last 4 digits'), findsOneWidget);
        expect(find.text('Debit card last 4 digits (optional)'), findsNothing);

        // Missing account last 4 -> blocked with exact message.
        await tester.ensureVisible(find.text('Save account'));
        await tester.tap(find.text('Save account'));
        await tester.pumpAndSettle();
        expect(saved, isNull);
        expect(
          find.text(
            "Enter the last 4 digits of your account number. They're on your passbook, cheque book or bank app.",
          ),
          findsOneWidget,
        );

        // Fill account last 4, leave debit last 4 empty while Has debit card is ON.
        await tester.enterText(
          find.widgetWithText(TextField, 'Account last 4 digits'),
          '4321',
        );
        await tester.ensureVisible(find.text('Save account'));
        await tester.tap(find.text('Save account'));
        await tester.pumpAndSettle();
        expect(saved, isNull);
        expect(
          find.text('Enter the last 4 digits on your debit card.'),
          findsOneWidget,
        );

        // Turn off Has debit card -> saves with accountLast4 only.
        await tester.ensureVisible(find.text('Has debit card'));
        await tester.tap(find.text('Has debit card'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save account'));
        await tester.tap(find.text('Save account'));
        await tester.pumpAndSettle();

        expect(saved, isNotNull);
        expect(saved!.accountLast4, '4321');
        expect(saved!.hasDebitCard, isFalse);
        expect(saved!.debitLast4, isNull);
      },
    );
  });
}
