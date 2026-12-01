import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Cashback: 5% on Amazon/Swiggy, capped at ₹1,000 cashback per
// statement cycle (cycle closes on the 10th), then 1%.
// RuPay Points: 10 pts per ₹150 on dining, capped at 5,000 pts a calendar
// month, then 2 pts per ₹150; 1 pt = ₹0.25.
void main() {
  test('under the cap: 5% of ₹2,400 = ₹120', () {
    final t = termsFor(cashback(), buy(2400, amazon));
    expect(t.rewards, rupees(120));
    expect(t.earned.zeroReason, isNull);
  });

  test('cap partly used: ₹100 room at 5%, the other ₹400 at 1%', () {
    // Earlier this cycle: ₹18,000 at 5% = ₹900 used; ₹100 room left.
    // ₹100 room covers ₹2,000 of the ₹2,400 (5% of ₹2,000 = ₹100).
    // The remaining ₹400 earns 1% = ₹4. Total ₹104.
    final s = history([paid(18000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final t = termsFor(cashback(), buy(2400, amazon), s: s);
    expect(t.earned.value, rupees(100));
    expect(t.earned.baseValue, rupees(4));
    expect(t.rewards, rupees(104));
    expect(t.earned.zeroReason, ZeroReason.capUsed);
  });

  test('cap used up: falls to 1% = ₹24', () {
    final s = history([paid(20000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final t = termsFor(cashback(), buy(2400, amazon), s: s);
    expect(t.earned.value, 0);
    expect(t.rewards, rupees(24));
  });

  test('spend in the previous cycle does not count against this one', () {
    // 10 Dec is the last day of the cycle 11 Nov – 10 Dec.
    final s = history([paid(20000, amazon, 'cb', DateTime(2026, 12, 10, 21))]);
    final t = termsFor(cashback(), buy(2400, amazon), s: s);
    expect(t.rewards, rupees(120));
  });

  test('points cap: 50 points of room, rest at base rate', () {
    // Earlier in December: ₹74,250 dining = 495 blocks × 10 = 4,950 pts.
    // Now ₹1,500 = 10 blocks × 10 = 100 pts, only 50 fit: 50 × ₹0.25 = ₹12.50.
    // 50 pts cover ₹750; the other ₹750 = 5 blocks × 2 = 10 pts = ₹2.50.
    // Total ₹15.
    final s = history([paid(74250, swiggy, 'rp', DateTime(2026, 12, 2))]);
    final t = termsFor(rupayPoints(), buy(1500, swiggy), s: s);
    expect(t.earned.value, 1250);
    expect(t.earned.baseValue, 250);
    expect(t.rewards, rupees(15));
  });

  test('cap status: ₹900 of ₹1,000 used, resets 11 Jan', () {
    final card = cashback();
    final s = history([paid(18000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final caps = capStatuses(card, s, cat, now);
    expect(caps.single.usedPaise, rupees(900));
    expect(caps.single.limitPaise, rupees(1000));
    expect(caps.single.resetsOn, DateTime(2027, 1, 11));
  });

  test(
    'points cap status is shown in rupees: 4,950 pts = ₹1,237.50 of ₹1,250',
    () {
      final card = rupayPoints();
      final s = history([paid(74250, swiggy, 'rp', DateTime(2026, 12, 2))]);
      final caps = capStatuses(card, s, cat, now);
      expect(caps.single.usedPaise, 123750);
      expect(caps.single.limitPaise, rupees(1250));
      expect(caps.single.resetsOn, DateTime(2027, 1, 1));
    },
  );

  group('spend cap (rate only on the first ₹35,000 a cycle)', () {
    // Cashback card's 5% partner rule, but capped on spend instead of cashback.
    final spendCap = catalogue((j) {
      final card = (j['cards'] as List)[0] as Map<String, dynamic>;
      card['caps'] = [
        {
          'id': 'partners',
          'period': 'statement_cycle',
          'limit_spend_inr': 35000,
        },
      ];
    });

    test('under the limit: 5% of ₹2,400 = ₹120', () {
      expect(
        termsFor(cashback(), buy(2400, amazon), c: spendCap).rewards,
        12000,
      );
    });

    test('crossing it: ₹1,000 at 5% + ₹1,400 at 1% = ₹50 + ₹14', () {
      // ₹34,000 already this cycle → ₹1,000 of room.
      final s = history([paid(34000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
      final t = termsFor(cashback(), buy(2400, amazon), s: s, c: spendCap);
      expect(t.earned.value, rupees(50));
      expect(t.earned.baseValue, rupees(14));
      expect(t.earned.zeroReason, ZeroReason.capUsed);
    });

    test('status shows spend used of the spend limit', () {
      final s = history([paid(34000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
      final cap = capStatuses(cashback(), s, spendCap, now).single;
      expect(cap.usedPaise, rupees(34000));
      expect(cap.limitPaise, rupees(35000));
    });
  });

  test('over_cap none: past the cap the bank pays nothing (ICICI)', () {
    final none = catalogue((j) {
      final card = (j['cards'] as List)[0] as Map<String, dynamic>;
      ((card['caps'] as List)[0] as Map<String, dynamic>)['over_cap'] = 'none';
    });
    // ₹900 of the ₹1,000 cap used; ₹2,400 → ₹100 (room) and nothing on the rest.
    final s = history([paid(18000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final t = termsFor(cashback(), buy(2400, amazon), s: s, c: none);
    expect(t.rewards, rupees(100));
    expect(t.earned.baseValue, 0);
  });

  test(
    'fractional points: 0.7 per ₹100 on ₹1,000 = 7 points, on ₹4,143 = 28',
    () {
      final c = catalogue((j) {
        final card = (j['cards'] as List)[1] as Map<String, dynamic>;
        (card['earn'] as List).insert(0, {
          'match': {
            'categories': ['grocery'],
          },
          'label': '0.7 points per ₹100 on groceries',
          'points': 0.7,
          'per_inr': 100,
        });
      });
      // ₹1,000 = 10 blocks × 0.7 = 7 pts × ₹0.25 = ₹1.75.
      expect(termsFor(rupayPoints(), buy(1000, grocer), c: c).rewards, 175);
      // ₹4,143 = 41 blocks × 0.7 = 28.7 → 28 pts × ₹0.25 = ₹7.
      expect(
        termsFor(rupayPoints(), buy(4143, grocer), c: c).rewards,
        rupees(7),
      );
    },
  );

  test('a rule can value its points differently (two currencies)', () {
    // RuPay Points default: 2 pts per ₹150 at the card's ₹0.25 → ₹1,500 = 20 pts = ₹5.
    // With this rule's own ₹0.10: 20 × ₹0.10 = ₹2.
    final c = catalogue((j) {
      final card = (j['cards'] as List)[1] as Map<String, dynamic>;
      ((card['earn'] as List).last as Map<String, dynamic>)['point_value_inr'] =
          0.10;
    });
    expect(termsFor(rupayPoints(), buy(1500, grocer)).rewards, rupees(5));
    expect(termsFor(rupayPoints(), buy(1500, grocer), c: c).rewards, rupees(2));
  });
}
