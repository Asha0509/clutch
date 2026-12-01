import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Some cards earn nothing abroad (ICICI Amazon Pay); others earn more (IDFC 10X).
void main() {
  test(
    'a "no rewards abroad" rule: ₹10,000 international earns 0, pays 3.5%',
    () {
      final c = catalogue(
        (j) => ((j['cards'] as List)[0]['earn'] as List).insert(0, {
          'match': {'international': true},
          'label': 'No rewards on international spends',
          'rate_pct': 0,
        }),
      );
      final abroad = termsFor(
        cashback(),
        buy(10000, grocer, international: true),
        c: c,
      );
      expect(abroad.rewards, 0);
      expect(abroad.fees, rupees(350));
      // Domestic still earns 1%.
      expect(
        termsFor(cashback(), buy(10000, grocer), c: c).rewards,
        rupees(100),
      );
    },
  );

  test('a bonus abroad: 10 points per ₹150 instead of 2', () {
    // RuPay Points: ₹1,500 abroad = 10 blocks × 10 = 100 pts × ₹0.25 = ₹25.
    final c = catalogue(
      (j) => ((j['cards'] as List)[1]['earn'] as List).insert(0, {
        'match': {'international': true},
        'label': '10 points per ₹150 abroad',
        'points': 10,
        'per_inr': 150,
      }),
    );
    final t = termsFor(
      rupayPoints(),
      buy(1500, grocer, international: true),
      c: c,
    );
    expect(t.rewards, rupees(25));
  });
}
