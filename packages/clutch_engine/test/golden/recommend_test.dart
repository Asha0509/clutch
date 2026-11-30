import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  test('Croma ₹20,000 at the counter: Cashback with the 5% offer', () {
    // Cashback:
    //   offer 5% of ₹20,000                            = ₹1,000.00
    //   rewards 1% (Croma isn't a 5% partner)           =   ₹200.00
    //   milestone: no Q4 spend yet → chance 0.5:
    //     ₹1,000 × 20,000/1,50,000 × 0.5                =    ₹66.66
    //   fee waiver: no spend yet → chance 0.5:
    //     ₹1,000 × 20,000/1,00,000 × 0.5                =   ₹100.00
    //   value                                           = ₹1,366.66
    // Flat (default): 1.5% = ₹300. Savings vs default = ₹1,066.66.
    final r = recommend(
      buy(20000, croma),
      Wallet(
        cards: [cashback(), flat(isDefault: true)],
        accounts: const [otherbankSavings],
      ),
      const TrackerState(),
      cat,
      now,
    );
    expect(r.best.methodId, 'cb');
    expect(r.best.valuePaise, 136666);
    expect(r.best.savedVsDefaultPaise, 106666);
    expect(r.best.reasonLines, [
      '5% instant discount at Croma, up to ₹3,500.',
      '1% on everything else.',
    ]);
    expect(r.best.offerLabel, '5% instant discount at Croma, up to ₹3,500');
    expect(r.best.working.map((l) => l.amountPaise), [
      100000,
      20000,
      6666,
      10000,
    ]);
    expect(r.others.map((o) => o.methodId), ['fl', 'ob:debit']);
    expect(r.others.first.whyNot, 'No offer here');
    expect(r.others.first.savedVsDefaultPaise, 0);
    expect(r.catalogueVersion, '2026.12.01-1');
    expect(r.sources.map((u) => u.toString()), [
      'https://example.com/testbank-cashback',
      'https://example.com/testbank-croma',
    ]);
    expect(r.note, isNull);
  });

  test('low-confidence merchant code adds a note', () {
    const guess = Merchant(
      name: 'Corner Shop',
      category: SpendCategory.grocery,
      confidence: 0.75,
    );
    final r = recommend(
      buy(500, guess),
      Wallet(cards: [flat()]),
      const TrackerState(),
      cat,
      now,
    );
    expect(
      r.note,
      'Rewards likely: the bank may see a different merchant code.',
    );
  });

  test('same inputs, same answer', () {
    Recommendation run() => recommend(
      buy(2400, amazon),
      Wallet(cards: [cashback(), rupayPoints(), flat()]),
      const TrackerState(),
      cat,
      now,
    );
    final a = run(), b = run();
    expect(a.best.methodId, b.best.methodId);
    expect(a.others.map((o) => o.methodId), b.others.map((o) => o.methodId));
  });
}
