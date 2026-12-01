import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// RuPay Points fuel waiver: 1% on ₹400–₹5,000, max ₹250 per statement cycle
// (cycle 19 Nov – 18 Dec). Fuel earns no points on this card.
void main() {
  test('fuel ₹2,000: no points, ₹20 surcharge waived', () {
    final t = termsFor(rupayPoints(), buy(2000, pump));
    expect(t.rewards, 0);
    expect(t.fuelWaiver, rupees(20));
  });

  test('outside the ₹400–₹5,000 band: no waiver', () {
    expect(termsFor(rupayPoints(), buy(6000, pump)).fuelWaiver, 0);
    expect(termsFor(rupayPoints(), buy(300, pump)).fuelWaiver, 0);
  });

  test('₹250 a cycle: ₹240 already waived leaves ₹10', () {
    // 6 × ₹4,000 × 1% = ₹240 earlier this cycle.
    final s = history([
      for (var d = 20; d < 26; d++)
        paid(4000, pump, 'rp', DateTime(2026, 11, d)),
    ]);
    expect(
      termsFor(rupayPoints(), buy(2000, pump), s: s).fuelWaiver,
      rupees(10),
    );
  });

  test('forex: Flat 1.5% of ₹10,000 = ₹150 minus 2% markup ₹200 = −₹50', () {
    final t = termsFor(flat(), buy(10000, grocer, international: true));
    expect(t.rewards, rupees(150));
    expect(t.fees, rupees(200));
    expect(t.value, -rupees(50));
  });

  test('forex applies only to international payments', () {
    expect(termsFor(flat(), buy(10000, grocer)).fees, 0);
  });

  test('a waiver limited to one fuel brand only applies there', () {
    final c = catalogue((j) {
      final card = (j['cards'] as List)[1] as Map<String, dynamic>;
      (card['fuel_waiver'] as Map<String, dynamic>)['merchants'] = ['swiggy'];
    });
    // City Fuels isn't the listed merchant: no waiver.
    expect(termsFor(rupayPoints(), buy(2000, pump), c: c).fuelWaiver, 0);
  });
}
