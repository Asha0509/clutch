import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Cashback: 5% at Amazon, ₹1,000 + GST = ₹1,180 a year from March,
// waived at ₹1,00,000. Otherbank Flat: 1.5%, free. Today is 11 Dec 2026.
void main() {
  final since = now.subtract(const Duration(days: 100));
  RenewalAdvice advise(
    List<ConfirmedPayment> pays, {
    DateTime? from,
    int benefits = 0,
    UserCard? card,
  }) => renewalAdvice(
    card ?? cashback(),
    history(pays),
    Wallet(cards: [cashback(), flat()]),
    cat,
    now,
    since: from ?? since,
    benefitsUsed: benefits,
  )!;
  List<ConfirmedPayment> monthly(int amount) => [
    for (final m in [10, 11, 12])
      paid(amount, amazon, 'cb', DateTime(2026, m, 1)),
  ];

  test('worth more than its fee: keep', () {
    // 3 × (5% − 1.5%) × ₹6,000 = ₹630 in 100 days × 3.65 = ₹2,299.50.
    final a = advise(monthly(6000));
    expect(a.extraRewardsPaise, 229950);
    expect(a.feePaise, rupees(1180));
    expect(a.netPaise, 111950);
    expect(a.verdict, RenewalVerdict.keep);
    expect(a.leftToWaivePaise, rupees(82000));
    expect(a.renewsOn, DateTime(2027, 3));
  });

  test('not worth it and the waiver is out of reach: ask or close', () {
    // 3 × 3.5% × ₹1,000 = ₹105 → ₹383.25; ₹97,000 left at ₹1,000 a month.
    final a = advise(monthly(1000));
    expect(a.extraRewardsPaise, 38325);
    expect(a.verdict, RenewalVerdict.askOrClose);
  });

  test('benefits they used can make it worth keeping', () {
    expect(
      advise(monthly(1000), benefits: rupees(800)).verdict,
      RenewalVerdict.keep,
    );
  });

  test('spending on other cards could still waive the fee', () {
    // ₹50,000 a month goes on Flat: 80 days at that pace covers ₹97,000.
    final a = advise([
      ...monthly(1000),
      for (final m in [10, 11, 12])
        paid(50000, grocer, 'fl', DateTime(2026, m, 2)),
    ]);
    expect(a.verdict, RenewalVerdict.reachWaiver);
  });

  test('waived, free and too early', () {
    final waived = advise([paid(100000, grocer, 'cb', DateTime(2026, 11, 1))]);
    expect((waived.verdict, waived.feePaise), (RenewalVerdict.free, 0));
    expect(advise([], card: flat()).verdict, RenewalVerdict.free);
    final early = advise(monthly(6000), from: DateTime(2026, 11, 11));
    expect(early.verdict, RenewalVerdict.tooEarly);
    expect(early.extraRewardsPaise, 0);
  });
}
