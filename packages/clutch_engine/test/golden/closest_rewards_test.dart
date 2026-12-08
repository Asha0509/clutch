import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Cashback: ₹1,50,000 a quarter, and the fee waived at ₹1,00,000 a year.
// RuPay Points: the fee waived at ₹50,000 a year.
void main() {
  List<(String, int)> closest(List<ConfirmedPayment> pays) => [
    for (final m in closestRewards(
      [cashback(), rupayPoints()],
      history(pays),
      cat,
      now,
    ))
      (m.cardId, m.remainingPaise),
  ];
  final sixty = paid(60000, grocer, 'cb', DateTime(2026, 10, 5));

  test('least more to spend comes first, across cards', () {
    expect(closest([sixty, paid(45000, grocer, 'rp', DateTime(2026, 2, 1))]), [
      ('rp', rupees(5000)),
      ('cb', rupees(40000)),
      ('cb', rupees(90000)),
    ]);
  });

  test('a target not started yet comes after those under way', () {
    expect(closest([sixty]), [
      ('cb', rupees(40000)),
      ('cb', rupees(90000)),
      ('rp', rupees(50000)),
    ]);
  });

  test('a reached target is left out', () {
    expect(closest([paid(50000, grocer, 'rp', DateTime(2026, 2, 1))]), [
      ('cb', rupees(100000)),
      ('cb', rupees(150000)),
    ]);
  });
}
