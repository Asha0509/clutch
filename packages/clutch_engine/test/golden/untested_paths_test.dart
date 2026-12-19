import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Paths a planted bug (mutation test, 12-19) changed without any test failing.
void main() {
  Transaction tx(
    String merchant,
    num rupeesAmount,
    DateTime at, {
    SpendCategory category = SpendCategory.dining,
    TxnDirection direction = TxnDirection.spend,
  }) => Transaction(
    id: '$merchant-$at-$direction',
    at: at,
    amountPaise: rupees(rupeesAmount),
    merchant: merchant,
    category: category,
    methodId: 'cb',
    direction: direction,
  );

  group('fixed vs variable spending', () {
    final d = DateTime(2026, 12, 5);
    final txns = [
      tx('Landlord', 20000, d, category: SpendCategory.rent),
      tx('Netflix', 649, d),
      tx('Netflix', 649, d.add(const Duration(days: 1))),
      tx('Swiggy', 450, d),
      tx('Swiggy', 50, d, direction: TxnDirection.refund),
    ];

    test('rent and known subscriptions are fixed; the rest variable', () {
      final s = splitFixed(txns, recurring: {'netflix'});
      expect(s.fixed, rupees(20000 + 649 * 2));
      expect(s.variable, rupees(400)); // ₹450 less the ₹50 refund
      final netflix = s.fixedMerchants.singleWhere(
        (m) => m.merchant == 'Netflix',
      );
      expect(netflix.totalPaise, rupees(1298));
    });

    test("the person's own choice wins", () {
      final s = splitFixed(
        txns,
        recurring: {'netflix'},
        chosen: {'netflix': false, 'swiggy': true},
      );
      expect(s.fixed, rupees(20000 + 400));
      expect(s.variable, rupees(1298));
    });
  });

  group('subscriptions', () {
    test('weekly needs three charges, not two', () {
      final two = [
        tx('Milk', 300, DateTime(2026, 12, 1)),
        tx('Milk', 300, DateTime(2026, 12, 8)),
      ];
      expect(detectSubscriptions(two, DateTime(2026, 12, 11)), isEmpty);
      final three = [...two, tx('Milk', 300, DateTime(2026, 12, 15))];
      expect(detectSubscriptions(three, DateTime(2026, 12, 18)), hasLength(1));
    });

    test('a monthly charge not seen for 1.5 months is no longer listed', () {
      final subs = [
        tx('Gym', 999, DateTime(2026, 8, 1)),
        tx('Gym', 999, DateTime(2026, 9, 1)),
      ];
      expect(detectSubscriptions(subs, DateTime(2026, 10, 15)), hasLength(1));
      expect(detectSubscriptions(subs, DateTime(2026, 10, 20)), isEmpty);
    });
  });

  test('a changed milestone shows in the rule changes', () {
    final before = cat.card('testbank-cashback', at: now)!;
    final after = catalogue((j) {
      final card = (j['cards'] as List).first as Map<String, dynamic>;
      card['milestones'] = [
        {
          'id': 'q',
          'spend_inr': 200000,
          'period': 'quarter',
          'value_inr': 1000,
          'label': '₹1,000 voucher',
        },
      ];
    }).card('testbank-cashback', at: now)!;
    final d = ruleDiffs(
      before,
      after,
    ).singleWhere((d) => d.label.contains('spend needed'));
    expect((d.before, d.after), ('₹1,50,000', '₹2,00,000'));
  });
}
