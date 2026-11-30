import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// RuPay Points: ₹500 fee, waived at ₹50,000 spend in the fee year
// (1 Jan – 31 Dec 2026). On 11 Dec: 345 days gone, 21 left.
void main() {
  Terms withPrior(num prior, num amount) => termsFor(
    rupayPoints(),
    buy(amount, grocer),
    s: history([paid(prior, grocer, 'rp', DateTime(2026, 2, 1))]),
  );

  test('this payment reaches the waiver: full ₹500', () {
    expect(withPrior(49000, 1500).feeWaiver, rupees(500));
  });

  test('on pace: ₹500 × 1,000/50,000 = ₹10', () {
    // Projected 48,000 × 365 / 345 = 50,782 ≥ 50,000.
    expect(withPrior(48000, 1000).feeWaiver, rupees(10));
  });

  test('already waived: 0', () {
    expect(withPrior(50000, 1000).feeWaiver, 0);
  });

  test('renewal alert 21 days out with the spend still needed', () {
    final card = rupayPoints();
    final s = history([paid(48000, grocer, 'rp', DateTime(2026, 2, 1))]);
    final a = dueAlerts(
      s,
      Wallet(cards: [card]),
      cat,
      now,
    ).where((a) => a.kind == AlertKind.renewalFee).single;
    expect(a.id, 'renewal-rp-2027-01-01');
    expect(a.title, 'Testbank RuPay Points renews in 21 days');
    expect(a.body, 'Spend ₹2,000 more by 31 Dec to waive the ₹500 fee.');
  });

  test('no renewal alert once waived', () {
    final s = history([paid(50000, grocer, 'rp', DateTime(2026, 2, 1))]);
    final alerts = dueAlerts(s, Wallet(cards: [rupayPoints()]), cat, now);
    expect(alerts.where((a) => a.kind == AlertKind.renewalFee), isEmpty);
  });
}
