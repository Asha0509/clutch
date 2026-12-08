import 'package:clutch_engine/clutch_engine.dart';
import 'package:clutch_engine/src/score.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// RuPay Points: ₹500 fee, waived at ₹50,000 spend in the fee year
// (1 Jan – 31 Dec 2026). Today is 11 Dec.
void main() {
  final card = rupayPoints();
  final asOf = DateTime(2026, 12, 8, 12);

  TrackerState state(
    num soFar, {
    List<ConfirmedPayment> pays = const [],
    DateTime? start,
  }) => TrackerState(
    payments: pays,
    spentSoFar: [
      SpentSoFar(
        cardId: 'rp',
        period: MilestonePeriod.feeYear,
        periodStart: start ?? DateTime(2026),
        amountPaise: rupees(soFar),
        asOf: asOf,
      ),
    ],
  );
  int spent(TrackerState s, {DateTime? at}) =>
      targetSpend(s, card, MilestonePeriod.feeYear, at ?? now);

  test(
    '₹100 short of the waiver: a ₹500 payment is worth the full ₹500 fee',
    () {
      final t = termsFor(card, buy(500, grocer), s: state(49900));
      expect(t.feeWaiver, rupees(500));
    },
  );

  test(
    'earlier payments are already in the figure, later ones add: 49,900 + 60',
    () {
      final s = state(
        49900,
        pays: [
          paid(20000, grocer, 'rp', DateTime(2026, 2, 1)),
          paid(60, grocer, 'rp', DateTime(2026, 12, 9)),
        ],
      );
      expect(spent(s), rupees(49960));
    },
  );

  test('a later refund comes off: 49,900 − 400', () {
    final s = state(
      49900,
      pays: [
        ConfirmedPayment(
          id: 'refund',
          purchase: buy(400, grocer, at: DateTime(2026, 12, 9)),
          methodId: 'rp',
          direction: TxnDirection.refund,
        ),
      ],
    );
    expect(spent(s), rupees(49500));
  });

  test('lapses in the next fee year, and is ignored before it was entered', () {
    expect(spent(state(49900), at: DateTime(2027, 1, 5)), 0);
    expect(spent(state(49900), at: DateTime(2026, 12, 1)), 0);
  });

  test('a figure for another fee year (renewal month changed) is ignored', () {
    expect(spent(state(49900, start: DateTime(2026, 3))), 0);
  });

  test('progress and the renewal alert use it', () {
    final s = state(49900);
    expect(
      milestoneStatuses(card, s, cat, now).single.spentPaise,
      rupees(49900),
    );
    final a = dueAlerts(
      s,
      Wallet(cards: [card]),
      cat,
      now,
    ).where((a) => a.kind == AlertKind.renewalFee).single;
    expect(a.body, 'Spend ₹100 more by 31 Dec to waive the ₹500 fee.');
  });

  test('asks only about periods with a target', () {
    final p = spendPeriodsFor(card, state(49900), cat, now).single;
    expect(p.period, MilestonePeriod.feeYear);
    expect(p.endsOn, DateTime(2026, 12, 31));
    expect(p.unlocks, ['₹500 annual fee waived']);
    expect(p.enteredOn, asOf);
  });
}
