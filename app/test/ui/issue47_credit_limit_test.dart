import 'package:clutch/ui/screens/alerts/alerts_screen.dart';
import 'package:clutch/ui/screens/cards/card_detail_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _LimitTestRepo extends FakeClutchRepository {
  _LimitTestRepo({this.initialLimitPaise, this.customAlerts})
    : super(now: fixedTestNow);

  int? initialLimitPaise;
  final List<ClutchAlert>? customAlerts;
  final List<({String cardId, int? limitPaise})> savedLimits = [];

  @override
  Future<int?> creditLimit(String cardId) async => initialLimitPaise;

  @override
  Future<void> setCreditLimit(String cardId, int? paise) async {
    initialLimitPaise = paise;
    savedLimits.add((cardId: cardId, limitPaise: paise));
  }

  @override
  Stream<List<ClutchAlert>> watchAlerts() =>
      customAlerts != null ? Stream.value(customAlerts!) : super.watchAlerts();
}

void main() {
  group('Issue #47 — Credit limit field & Card limit alert label', () {
    testWidgets(
      'CardDetailScreen edit sheet loads creditLimit, saves updated limit, and clears when blank',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _LimitTestRepo(initialLimitPaise: rupees(200000));

        await tester.pumpWidget(
          buildTestApp(
            repository: repo,
            child: const CardDetailScreen(cardId: 'c1'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Edit card'));
        await tester.pumpAndSettle();

        expect(find.text('Credit limit (₹, optional)'), findsOneWidget);
        expect(find.text('200000'), findsOneWidget);
        expect(
          find.text(
            'From your statement or bank app. Used to warn you when a lot of the limit is in use.',
          ),
          findsOneWidget,
        );

        // Update limit to ₹3,50,000.
        await tester.enterText(
          find.widgetWithText(TextField, 'Credit limit (₹, optional)'),
          '350000',
        );
        await tester.ensureVisible(find.text('Save changes'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();

        expect(repo.savedLimits, hasLength(1));
        expect(repo.savedLimits.single.cardId, 'c1');
        expect(repo.savedLimits.single.limitPaise, rupees(350000));

        // Re-open edit sheet, clear field -> saves null.
        await tester.tap(find.byTooltip('Edit card'));
        await tester.pumpAndSettle();
        expect(find.text('350000'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextField, 'Credit limit (₹, optional)'),
          '',
        );
        await tester.ensureVisible(find.text('Save changes'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();

        expect(repo.savedLimits, hasLength(2));
        expect(repo.savedLimits.last.limitPaise, isNull);
      },
    );

    testWidgets(
      'AlertsScreen labels limit- alerts as Card limit separately from Caps',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _LimitTestRepo(
          customAlerts: [
            ClutchAlert(
              id: 'limit-c1',
              kind: AlertKind.capNearlyUsed,
              topic: AlertTopic.capNearlyUsed,
              title: 'HDFC Millennia: 45% of the limit in use',
              body: '₹90,000 used of ₹2,00,000 limit.',
              actionLabel: 'View card',
              deepLink: '/cards/c1',
              createdAt: fixedTestNow,
            ),
            ClutchAlert(
              id: 'cap-c1',
              kind: AlertKind.capNearlyUsed,
              topic: AlertTopic.capNearlyUsed,
              title: 'Monthly cashback cap nearly full',
              body: '₹900 of ₹1,000 earned.',
              actionLabel: 'View card',
              deepLink: '/cards/c1',
              createdAt: fixedTestNow,
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const AlertsScreen()),
        );
        await tester.pumpAndSettle();

        // Both filter chips ("Card limit" and "Caps") appear separately.
        expect(find.widgetWithText(ChoiceChip, 'Card limit'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'Caps'), findsOneWidget);
        // The limit- alert row topic label reads "Card limit" (not "Cap nearly used").
        expect(find.text('Card limit'), findsNWidgets(2));
        expect(find.text('Cap nearly used'), findsOneWidget);

        // Selecting "Card limit" filters only the limit- alert.
        await tester.tap(find.widgetWithText(ChoiceChip, 'Card limit'));
        await tester.pumpAndSettle();
        expect(
          find.text('HDFC Millennia: 45% of the limit in use'),
          findsOneWidget,
        );
        expect(find.text('Monthly cashback cap nearly full'), findsNothing);
      },
    );
  });
}
