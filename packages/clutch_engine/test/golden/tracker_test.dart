import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  test('points card: ₹1,500 dining adds 100 points', () {
    final card = rupayPoints();
    final w = Wallet(cards: [card]);
    const s = TrackerState(pointsBalance: {'rp': 8400});
    final next = applyPayment(s, paid(1500, swiggy, 'rp', now), w, cat);
    expect(next.pointsBalance['rp'], 8500);
    expect(next.payments, hasLength(1));
  });

  test('points earned respect the cap from earlier payments', () {
    // 4,950 pts already this month → only 50 bonus + 10 base = 60 points.
    final card = rupayPoints();
    final w = Wallet(cards: [card]);
    var s = const TrackerState();
    s = applyPayment(
      s,
      paid(74250, swiggy, 'rp', DateTime(2026, 12, 2)),
      w,
      cat,
    );
    expect(s.pointsBalance['rp'], 4950);
    s = applyPayment(s, paid(1500, swiggy, 'rp', now), w, cat);
    expect(s.pointsBalance['rp'], 5010);
  });

  test(
    'cashback cards and accounts add no points; payments stay in date order',
    () {
      final w = Wallet(cards: [cashback()], accounts: const [otherbankSavings]);
      var s = const TrackerState();
      s = applyPayment(s, paid(500, grocer, 'cb', now), w, cat);
      s = applyPayment(
        s,
        paid(300, grocer, 'ob:upi', DateTime(2026, 12, 1)),
        w,
        cat,
      );
      expect(s.pointsBalance, isEmpty);
      expect(s.payments.map((p) => p.methodId), ['ob:upi', 'cb']);
    },
  );
}
