import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Cashback milestone: ₹1,50,000 in a calendar quarter → ₹1,000.
// Q4 = 1 Oct – 31 Dec: 92 days. On 11 Dec, 72 days are gone (incl. today)
// and 21 are left. A ₹3,000 grocery payment.
void main() {
  Terms withPrior(num prior) => termsFor(
    cashback(),
    buy(3000, grocer),
    s: history([paid(prior, grocer, 'cb', DateTime(2026, 10, 5))]),
  );

  test('this payment crosses it: full ₹1,000', () {
    final t = withPrior(148000);
    expect(t.milestone, rupees(1000));
    expect(t.completesMilestone, isTrue);
  });

  test('on pace: ₹1,000 × 3,000/1,50,000 × 1 = ₹20', () {
    // Projected 1,20,000 × 92 / 72 = 1,53,333 ≥ 1,50,000 → chance 1.
    expect(withPrior(120000).milestone, rupees(20));
  });

  test('behind pace but reachable: × 0.5 = ₹10', () {
    // Projected 1,00,000 × 92 / 72 = 1,27,777: short.
    // Needs ₹50,000 in 21 days; 3× pace = 3 × 1,00,000/72 × 21 = ₹87,500. Reachable.
    expect(withPrior(100000).milestone, rupees(10));
  });

  test('out of reach: 0', () {
    // Needs ₹90,000 in 21 days; 3× pace = 3 × 60,000/72 × 21 = ₹52,500.
    expect(withPrior(60000).milestone, 0);
  });

  test('already reached this quarter: 0', () {
    expect(withPrior(150000).milestone, 0);
  });

  test('rent is excluded from milestone spend', () {
    final t = termsFor(
      cashback(),
      buy(3000, landlord),
      s: history([paid(148000, grocer, 'cb', DateTime(2026, 10, 5))]),
    );
    expect(t.milestone, 0);
  });

  test('status: ₹1,00,000 of ₹1,50,000, behind, ₹16,666 a week needed', () {
    // ₹50,000 left over 21 days → 50,000 × 7 / 21 = ₹16,666.66.
    final s = history([paid(100000, grocer, 'cb', DateTime(2026, 10, 5))]);
    final ms = milestoneStatuses(cashback(), s, cat, now).first;
    expect(ms.spentPaise, rupees(100000));
    expect(ms.onTrack, isFalse);
    expect(ms.weeklyNeededPaise, 1666666);
    expect(ms.endsOn, DateTime(2026, 12, 31));
  });
}
