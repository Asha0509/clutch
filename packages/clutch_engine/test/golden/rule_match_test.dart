import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

Catalogue withRule(Map<String, Object?> rule) =>
    catalogue((j) => ((j['cards'] as List)[0]['earn'] as List).insert(0, rule));

void main() {
  test('weekend-only rate: 10% Sat/Sun dining, 1% on Friday', () {
    final c = withRule({
      'match': {
        'categories': ['dining'],
        'days_of_week': [6, 7],
      },
      'label': '10% on weekend dining',
      'rate_pct': 10,
    });
    const restaurant = Merchant(
      name: 'Bistro',
      category: SpendCategory.dining,
      mcc: '5812',
    );
    final sat = DateTime(2026, 12, 12, 20);
    expect(
      termsFor(cashback(), buy(1000, restaurant, at: sat), c: c).rewards,
      rupees(100),
    );
    expect(
      termsFor(cashback(), buy(1000, restaurant), c: c).rewards,
      rupees(10),
    ); // Friday → 1%
  });

  test('per-payment ceiling: 0.5% up to ₹2,000, the next rule above', () {
    final c = withRule({
      'match': {
        'categories': ['grocery'],
      },
      'label': '0.5% on groceries up to ₹2,000',
      'rate_pct': 0.5,
      'max_txn_inr': 2000,
    });
    expect(termsFor(cashback(), buy(2000, grocer), c: c).rewards, rupees(10));
    expect(
      termsFor(cashback(), buy(2001, grocer), c: c).rewards,
      2001,
    ); // 1% default
  });

  test('require_all: Swiggy only on MCC 5812', () {
    final c = withRule({
      'match': {
        'merchants': ['swiggy'],
        'mccs': ['5812'],
        'require_all': true,
      },
      'label': '10% on Swiggy food',
      'rate_pct': 10,
    });
    expect(termsFor(cashback(), buy(500, swiggy), c: c).rewards, rupees(50));
    const instamart = Merchant(
      name: 'Swiggy',
      category: SpendCategory.grocery,
      mcc: '5411',
    );
    // Swiggy, but not 5812: falls to the 5% partner rule.
    expect(termsFor(cashback(), buy(500, instamart), c: c).rewards, rupees(25));
  });
}
