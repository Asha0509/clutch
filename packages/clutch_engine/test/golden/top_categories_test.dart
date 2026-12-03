import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// A OneCard-style card: 1 point per ₹50; 5 points per ₹50 on the user's top 2
// categories this month, if ₹750+ went to at least 3 categories. ₹0.25 a point.
// Today is 11 Dec 2026.
void main() {
  final c = catalogue((j) {
    (j['cards'] as List).add({
      'id': 'testbank-top2',
      'bank': 'Testbank',
      'name': 'Top 2',
      'networks': ['visa'],
      'earn': [
        {
          'match': {
            'top_categories': {
              'count': 2,
              'min_categories': 3,
              'min_per_category_inr': 750,
            },
          },
          'label': '5X on your top 2 categories',
          'points': 5,
          'per_inr': 50,
        },
        {
          'match': {'default': true},
          'label': '1 point per ₹50',
          'points': 1,
          'per_inr': 50,
        },
      ],
      'point_value_inr': {'statement_credit': 0.25},
      'source': {'url': 'https://example.test', 'verified_at': '2026-12-01'},
    });
  });
  final card = UserCard(
    id: 't2',
    catalogueCardId: 'testbank-top2',
    bank: 'Testbank',
    name: 'Top 2',
    last4: '2222',
    network: CardNetwork.visa,
    billingDay: 1,
    dueDay: 20,
    anniversaryMonth: 1,
  );
  ConfirmedPayment p(num rs, Merchant m, int day) =>
      paid(rs, m, 't2', DateTime(2026, 12, day));
  // This month: grocery ₹5,000, dining ₹3,000, electronics ₹800.
  final month = history([
    p(5000, grocer, 2),
    p(3000, swiggy, 4),
    p(800, croma, 6),
  ]);

  test('dining is in the top 2: ₹1,000 → 100 points × ₹0.25 = ₹25', () {
    expect(
      termsFor(card, buy(1000, swiggy), s: month, c: c).rewards,
      rupees(25),
    );
  });

  test('electronics is 3rd: base 20 points = ₹5', () {
    expect(termsFor(card, buy(1000, croma), s: month, c: c).rewards, rupees(5));
  });

  test('only 2 categories at ₹750+: no bonus yet, base ₹5', () {
    final two = history([p(5000, grocer, 2), p(3000, swiggy, 4)]);
    expect(termsFor(card, buy(1000, swiggy), s: two, c: c).rewards, rupees(5));
  });

  test('this payment counts: ₹800 electronics makes the 3rd category', () {
    final two = history([p(5000, grocer, 2), p(3000, swiggy, 4)]);
    // Dining stays top 2 once electronics qualifies: grocery and dining lead.
    expect(termsFor(card, buy(800, croma), s: two, c: c).rewards, rupees(4));
  });

  test('on the last day, last month no longer counts', () {
    // 31 Dec: no days left, so November's pattern weighs nothing.
    final old = history([
      paid(5000, grocer, 't2', DateTime(2026, 11, 2)),
      paid(3000, croma, 't2', DateTime(2026, 11, 4)),
      paid(800, swiggy, 't2', DateTime(2026, 11, 6)),
    ]);
    final at = DateTime(2026, 12, 31, 20);
    expect(
      termsFor(
        card,
        buy(1000, swiggy, at: at),
        s: old,
        c: c,
        at: at,
      ).rewards,
      rupees(5),
    );
  });

  test('early in the month, last month predicts the ranking', () {
    // 2 Dec, nothing spent yet this month. November: grocery ₹5,000,
    // dining ₹3,000, electronics ₹800 → projected ≈ 29/31 of that → dining
    // stays top 2 and 3 categories clear ₹750.
    final nov = history([
      paid(5000, grocer, 't2', DateTime(2026, 11, 2)),
      paid(3000, swiggy, 't2', DateTime(2026, 11, 4)),
      paid(900, croma, 't2', DateTime(2026, 11, 6)),
    ]);
    final at = DateTime(2026, 12, 2, 10);
    expect(
      termsFor(
        card,
        buy(1000, swiggy, at: at),
        s: nov,
        c: c,
        at: at,
      ).rewards,
      rupees(25),
    );
  });
}
