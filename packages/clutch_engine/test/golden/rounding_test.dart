import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Some banks credit cashback in whole rupees per transaction, rounded down
// (SBI Cashback T&C 11.1(v): ₹2,999 × 5% = ₹149).
void main() {
  final rounding = catalogue(
    (j) => (j['cards'] as List)[0]['reward_rounding'] = 'rupee_down',
  );

  test('₹2,999 × 5% = ₹149.95 → ₹149 when the bank rounds down', () {
    final t = termsFor(cashback(), buy(2999, amazon), c: rounding);
    expect(t.rewards, rupees(149));
  });

  test('without the rule the engine keeps paise: ₹149.95', () {
    expect(termsFor(cashback(), buy(2999, amazon)).rewards, 14995);
  });

  test('base rate over the cap is rounded too: ₹100 + 1% of ₹455 = ₹104', () {
    // ₹900 of the cap used; ₹2,455 at 5% = ₹122.75 → ₹122; room ₹100.
    // ₹100 covers 2,455 × 100/122 = ₹2,012.29; the rest ₹442.71 at 1% = ₹4.42 → ₹4.
    final s = history([paid(18000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final t = termsFor(cashback(), buy(2455, amazon), s: s, c: rounding);
    expect(t.earned.value, rupees(100));
    expect(t.earned.baseValue, rupees(4));
  });
}
