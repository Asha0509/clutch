import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  final card = rupayPoints();
  final rules = cat.card(card.catalogueCardId)!;

  test('points card: ₹1,500 dining earns 100 points', () {
    final pay = paid(1500, swiggy, 'rp', now);
    expect(pointsEarned(pay, card, rules, const TrackerState(), cat), 100);
  });

  test('points earned respect the cap from earlier payments', () {
    // 4,950 pts already this month → only 50 bonus + 10 base = 60 points.
    final earlier = paid(74250, swiggy, 'rp', DateTime(2026, 12, 2));
    expect(pointsEarned(earlier, card, rules, const TrackerState(), cat), 4950);
    final s = history([earlier]);
    expect(
      pointsEarned(paid(1500, swiggy, 'rp', now), card, rules, s, cat),
      60,
    );
  });

  test('cashback cards earn no points', () {
    final cb = cashback();
    final pay = paid(500, grocer, 'cb', now);
    expect(
      pointsEarned(
        pay,
        cb,
        cat.card(cb.catalogueCardId)!,
        const TrackerState(),
        cat,
      ),
      0,
    );
  });
}
