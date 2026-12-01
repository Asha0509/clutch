import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Rules banks publish that the first schema couldn't hold (issue #3).
void main() {
  // Cashback card's 5% partner rule with a ₹249 minimum (like HDFC Swiggy's 10%).
  final withMin = catalogue(
    (j) => ((j['cards'] as List)[0]['earn'] as List)[0]['min_txn_inr'] = 249,
  );

  test('per-rule minimum: ₹249 earns 5% = ₹12.45', () {
    expect(termsFor(cashback(), buy(249, swiggy), c: withMin).rewards, 1245);
  });

  test('per-rule minimum: ₹200 falls to the 1% rule = ₹2', () {
    final t = termsFor(cashback(), buy(200, swiggy), c: withMin);
    expect(t.rewards, rupees(2));
    expect(t.earned.rule!.label, '1% on everything else');
  });

  test('a rule can earn on codes the card otherwise excludes', () {
    // Swiggy paid under the fuel code 5541 (excluded) still earns 5% when the
    // partner rule says it ignores exclusions: ₹1,000 × 5% = ₹50.
    const swiggyOnFuelCode = Merchant(
      name: 'Swiggy',
      category: SpendCategory.dining,
      mcc: '5541',
      confidence: 0.9,
    );
    final ignores = catalogue(
      (j) =>
          ((j['cards'] as List)[0]['earn'] as List)[0]['ignores_exclusions'] =
              true,
    );
    expect(termsFor(cashback(), buy(1000, swiggyOnFuelCode)).rewards, 0);
    expect(
      termsFor(cashback(), buy(1000, swiggyOnFuelCode), c: ignores).rewards,
      rupees(50),
    );
  });

  group('fees', () {
    Surcharge sc(Map<String, Object?> j) => Surcharge.fromJson({
      'mccs': ['4900'],
      'label': 'fee',
      ...j,
    });

    test('flat ₹199 per payment', () {
      expect(surchargeFee(sc({'flat_inr': 199}), rupees(25000)), rupees(199));
    });

    test('1% capped at ₹3,000: ₹5,00,000 rent → ₹3,000', () {
      expect(
        surchargeFee(sc({'pct': 1, 'max_inr': 3000}), rupees(500000)),
        rupees(3000),
      );
    });

    final monthly = sc({
      'pct': 1,
      'period_threshold_inr': 50000,
      'threshold_period': 'calendar_month',
    });

    test('monthly threshold: under ₹50,000 in total, no fee', () {
      expect(
        surchargeFee(monthly, rupees(20000), priorInPeriodPaise: rupees(25000)),
        0,
      );
    });

    test('the payment that crosses it pays 1% on the whole month: ₹600', () {
      // ₹45,000 earlier + ₹15,000 now = ₹60,000 → 1% = ₹600.
      expect(
        surchargeFee(monthly, rupees(15000), priorInPeriodPaise: rupees(45000)),
        rupees(600),
      );
    });

    test('after crossing, each payment pays 1% of itself: ₹100', () {
      expect(
        surchargeFee(monthly, rupees(10000), priorInPeriodPaise: rupees(60000)),
        rupees(100),
      );
    });

    test('basis "excess": only the part above ₹50,000: ₹100', () {
      final excess = sc({
        'pct': 1,
        'period_threshold_inr': 50000,
        'basis': 'excess',
      });
      expect(
        surchargeFee(excess, rupees(15000), priorInPeriodPaise: rupees(45000)),
        rupees(100),
      );
    });

    test('threshold counts earlier payments on the card this cycle', () {
      // Cashback card (cycle closes on the 10th): ₹45,000 of utilities on
      // 2 Dec is the previous cycle; ₹45,000 on 11 Dec 09:00 is this one.
      final c = catalogue((j) {
        ((j['cards'] as List)[0]['surcharges'] as List).add({
          'mccs': ['4900'],
          'pct': 1,
          'period_threshold_inr': 50000,
          'label': '1% on utilities over ₹50,000 a cycle',
        });
      });
      const power = Merchant(
        name: 'Power Co',
        category: SpendCategory.utilities,
        mcc: '4900',
      );
      final lastCycle = history([
        paid(45000, power, 'cb', DateTime(2026, 12, 2)),
      ]);
      final thisCycle = history([
        paid(45000, power, 'cb', DateTime(2026, 12, 11, 9)),
      ]);
      expect(
        termsFor(cashback(), buy(15000, power), s: lastCycle, c: c).fees,
        0,
      );
      expect(
        termsFor(cashback(), buy(15000, power), s: thisCycle, c: c).fees,
        rupees(600),
      );
    });
  });

  test('per-payment reward cap: 5% of ₹4,000 = ₹200, capped at ₹100', () {
    final c = catalogue(
      (j) =>
          ((j['cards'] as List)[0]['earn'] as List)[0]['max_reward_inr'] = 100,
    );
    expect(termsFor(cashback(), buy(4000, amazon), c: c).rewards, rupees(100));
  });

  test('cycle minimum: nothing until the cycle reaches ₹10,000', () {
    final c = catalogue(
      (j) => (j['cards'] as List)[0]['min_cycle_spend_inr'] = 10000,
    );
    final t = termsFor(cashback(), buy(2400, amazon), c: c);
    expect(t.rewards, 0);
    expect(t.earned.zeroReason, ZeroReason.cycleMinimum);
    // ₹8,000 earlier this cycle + ₹2,400 = ₹10,400: earns 5% = ₹120.
    final s = history([paid(8000, grocer, 'cb', DateTime(2026, 12, 11, 9))]);
    expect(
      termsFor(cashback(), buy(2400, amazon), s: s, c: c).rewards,
      rupees(120),
    );
  });
}
