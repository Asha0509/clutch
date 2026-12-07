import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

Statement st(DateTime d, int? points) => Statement(
  cardId: 'rp',
  statementDate: d,
  dueDate: d.add(const Duration(days: 20)),
  totalDuePaise: 0,
  pointsBalance: points,
);

void main() {
  final card = rupayPoints();

  test('predicted vs statement points per cycle; error in basis points', () {
    // Two ₹1,500 dining payments = 100 + 100 points; statement shows +190.
    final s = history([
      paid(1500, swiggy, 'rp', DateTime(2026, 11, 22)),
      paid(1500, swiggy, 'rp', DateTime(2026, 12, 5)),
    ]);
    final a = pointsAccuracy(
      card,
      [st(DateTime(2026, 12, 18), 1190), st(DateTime(2026, 11, 18), 1000)],
      s,
      cat,
    );
    expect(a.cycles, hasLength(1));
    expect(a.cycles.single.predictedPoints, 200);
    expect(a.cycles.single.statementPoints, 190);
    expect(a.errorBp, 526); // 10 / 190 = 5.26%
  });

  test('a payment on the statement date belongs to the cycle it closes', () {
    final s = history([
      paid(1500, swiggy, 'rp', DateTime(2026, 10, 18, 15)), // previous cycle
      paid(1500, swiggy, 'rp', DateTime(2026, 11, 18, 15)), // this cycle
    ]);
    final a = pointsAccuracy(
      card,
      [st(DateTime(2026, 10, 18), 1000), st(DateTime(2026, 11, 18), 1100)],
      s,
      cat,
    );
    expect(a.cycles.single.predictedPoints, 100);
  });

  test('a refund takes its points back', () {
    final buy = paid(1500, swiggy, 'rp', DateTime(2026, 11, 22));
    final refund = ConfirmedPayment(
      id: 'refund',
      purchase: Purchase(
        amountPaise: buy.purchase.amountPaise,
        merchant: swiggy,
        channel: PayChannel.cardTap,
        at: DateTime(2026, 11, 25),
      ),
      methodId: 'rp',
      direction: TxnDirection.refund,
    );
    final a = pointsAccuracy(
      card,
      [st(DateTime(2026, 11, 18), 500), st(DateTime(2026, 12, 18), 500)],
      history([buy, refund]),
      cat,
    );
    expect(a.cycles.single.predictedPoints, 0);
    expect(a.errorBp, isNull); // nothing earned, nothing to compare
  });

  test('redemption cycles and statements without points are skipped', () {
    final s = history([paid(1500, swiggy, 'rp', DateTime(2026, 11, 22))]);
    final a = pointsAccuracy(
      card,
      [
        st(DateTime(2026, 10, 18), 4000),
        st(DateTime(2026, 11, 18), 900), // redeemed: not comparable
        st(DateTime(2026, 12, 1), null), // SMS statement, no points
        st(DateTime(2026, 12, 18), 1000),
      ],
      s,
      cat,
    );
    expect(a.cycles, hasLength(1));
    expect(a.cycles.single.from, DateTime(2026, 11, 18));
    expect(a.cycles.single.predictedPoints, 100);
    expect(a.errorBp, 0);
  });
}
