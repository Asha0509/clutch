import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// They hold Otherbank Flat (1.5%, free). Testbank Cashback gives 5% at Amazon
// (at most ₹1,000 a cycle), costs ₹1,000 + GST, free from ₹1,00,000 a year.
void main() {
  final w = Wallet(cards: [flat()]);

  /// [amount] at Amazon on 1 Oct, 1 Nov and 1 Dec, and 7 small grocery buys,
  /// where Cashback's 1% loses to Flat.
  List<Purchase> spends(int amount) => [
    for (final m in [10, 11, 12]) buy(amount, amazon, at: DateTime(2026, m, 1)),
    for (var d = 1; d <= 7; d++) buy(100, grocer, at: DateTime(2026, 11, d)),
  ];
  NewCards suggest(List<Purchase> p, {DateTime? since}) =>
      suggestNewCards(p, w, cat, now, since: since ?? DateTime(2026, 6));
  NewCard? cashbackIn(NewCards n) => n.cards
      .where((c) => c.catalogueCardId == 'testbank-cashback')
      .firstOrNull;

  test('₹6,000 a month: ₹2,555 more, less ₹1,180 fee = ₹1,375 a year', () {
    // 3 × (₹300 − ₹90) = ₹630 in 90 days × 365/90 = ₹2,555.
    // ₹18,000 × 365/90 = ₹73,000 a year: below the waiver.
    final card = cashbackIn(suggest(spends(6000)))!;
    expect(card.morePaisePerYear, rupees(2555));
    expect(card.feePaisePerYear, rupees(1180));
    expect(card.netPaisePerYear, rupees(1375));
    expect(card.feeWaived, isFalse);
    expect(card.bestFor, [SpendCategory.electronics]);
  });

  test('₹10,000 a month reaches the waiver: no fee', () {
    // 3 × (₹500 − ₹150) = ₹1,050 × 365/90 = ₹4,258.33; ₹1,21,666 a year moved.
    final card = cashbackIn(suggest(spends(10000)))!;
    expect(card.feeWaived, isTrue);
    expect(card.netPaisePerYear, 425833);
  });

  test('a gain below ₹500 after the fee is not suggested', () {
    // 3 × (₹150 − ₹45) = ₹315 → ₹1,277 − ₹1,180 = ₹97.
    expect(cashbackIn(suggest(spends(3000))), isNull);
  });

  test('a card they hold is never suggested', () {
    final n = suggestNewCards(
      spends(10000),
      Wallet(cards: [flat(), cashback()]),
      cat,
      now,
      since: DateTime(2026, 6),
    );
    expect(cashbackIn(n), isNull);
    expect(n.enoughHistory, isTrue);
  });

  test('too little history says so instead of guessing', () {
    final n = suggest(spends(10000), since: DateTime(2026, 11, 11));
    expect(n.cards, isEmpty);
    expect(n.enoughHistory, isFalse);
    expect(n.daysKnown, 30);
  });
}
