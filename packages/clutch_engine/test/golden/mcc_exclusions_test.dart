import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  test('rent (6513) earns nothing on Cashback and costs a 1% fee', () {
    // ₹20,000 rent: rewards 0, milestone and fee waiver 0 (excluded),
    // surcharge 1% = ₹200. Value −₹200.
    final t = termsFor(cashback(), buy(20000, landlord));
    expect(t.rewards, 0);
    expect(t.earned.zeroReason, ZeroReason.mccExcluded);
    expect(t.milestone, 0);
    expect(t.feeWaiver, 0);
    expect(t.fees, rupees(200));
    expect(t.value, -rupees(200));
  });

  test('rent goes on Flat (1.5% = ₹300) and says why Cashback lost', () {
    final r = recommend(
      buy(20000, landlord),
      Wallet(cards: [cashback(), flat()]),
      const TrackerState(),
      cat,
      now,
    );
    expect(r.best.methodId, 'fl');
    expect(r.best.valuePaise, rupees(300));
    final cb = r.others.single;
    expect(cb.valuePaise, -rupees(200));
    expect(cb.whyNot, 'Rent earns no rewards on this card');
  });

  test('fuel (5541) earns no rewards on Cashback', () {
    final t = termsFor(cashback(), buy(2000, pump));
    expect(t.rewards, 0);
    expect(t.earned.zeroReason, ZeroReason.mccExcluded);
  });

  test('under the ₹100 minimum earns nothing', () {
    final t = termsFor(cashback(), buy(80, grocer));
    expect(t.rewards, 0);
    expect(t.earned.zeroReason, ZeroReason.underMinimum);
  });
}
