import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Last 90 days on Cashback: ₹6,000 at Amazon on 1 Oct, 1 Nov and 1 Dec
// (three different cycles, so the ₹1,000 cap never bites).
void main() {
  final s = history([
    paid(6000, amazon, 'cb', DateTime(2026, 10, 1)),
    paid(6000, amazon, 'cb', DateTime(2026, 11, 1)),
    paid(6000, amazon, 'cb', DateTime(2026, 12, 1)),
  ]);
  final before = catalogue((j) => j['changes'] = []);

  test('announced cut 5% → 3% costs ₹1,460 a year', () {
    // Old: 3 × ₹300 = ₹900. New: 3 × ₹180 = ₹540. ₹360 over 90 days × 365/90 = ₹1,460.
    final changes = priceChanges(
      before,
      cat,
      s,
      Wallet(cards: [cashback(), flat()]),
      now,
    );
    final ch = changes.single;
    expect(ch.id, 'testbank-cashback-2027-01');
    expect(ch.impactPaisePerYear, rupees(1460));
    expect(ch.effectiveOn, DateTime(2027));
    expect(ch.diffs.single.label, '5% on Amazon and Swiggy');
    expect(ch.diffs.single.before, '5%');
    expect(ch.diffs.single.after, '3%');
    // ₹18,000 over 90 days = ₹6,000 a month.
    expect(ch.basis, contains('about ₹6,000 a month'));
    // Flat 1.5% (₹270) is still worse than 3% (₹540): just keep the card.
    expect(ch.actions.single.title, 'Keep using Testbank Cashback');
  });

  test('rules changed in the new catalogue: 5% → 1%, move spend to Flat', () {
    // Old ₹900, new 1% = 3 × ₹60 = ₹180. ₹720 × 365/90 = ₹2,920 a year.
    // Flat 1.5% on ₹18,000 = ₹270 vs ₹180 → saves ₹90 × 365/90 = ₹365 a year.
    final after = catalogue((j) {
      j['changes'] = [];
      j['version'] = '2026.12.12-1';
      ((j['cards'] as List)[0]['earn'] as List)[0]['rate_pct'] = 1;
    });
    final ch = priceChanges(
      before,
      after,
      s,
      Wallet(cards: [cashback(), flat()]),
      now,
    ).single;
    expect(ch.id, 'testbank-cashback-2026.12.12-1');
    expect(ch.impactPaisePerYear, rupees(2920));
    expect(ch.diffs.single.before, '5%');
    expect(ch.diffs.single.after, '1%');
    expect(ch.actions.first.title, 'Move this spend to Otherbank Flat');
    expect(ch.actions.first.savesPaisePerYear, rupees(365));
    expect(ch.actions.first.recommended, isTrue);
  });

  test('fee rise counts in full: +₹500 a year', () {
    final after = catalogue((j) {
      j['changes'] = [];
      ((j['cards'] as List)[0]['fee'] as Map)['annual_inr'] = 1500;
    });
    final ch = priceChanges(
      before,
      after,
      s,
      Wallet(cards: [cashback()]),
      now,
    ).single;
    expect(ch.impactPaisePerYear, rupees(500));
    expect(ch.diffs.single.label, 'Annual fee');
  });

  test('cards the user does not hold are ignored', () {
    expect(priceChanges(before, cat, s, Wallet(cards: [flat()]), now), isEmpty);
  });
}
