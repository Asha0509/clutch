import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  List<ClutchAlert> alertsFor(
    List<UserCard> cards,
    TrackerState s, {
    Catalogue? c,
  }) => dueAlerts(s, Wallet(cards: cards), c ?? cat, now);

  test('bill due in 2 days, with what Clutch tracked last cycle', () {
    // Closes on the 5th, due on the 13th: statement 5 Dec, due 13 Dec.
    final card = UserCard(
      id: 'd',
      catalogueCardId: 'otherbank-flat',
      bank: 'Otherbank',
      name: 'Flat',
      last4: '3333',
      network: CardNetwork.visa,
      billingDay: 5,
      dueDay: 13,
      anniversaryMonth: 8,
    );
    final s = history([paid(12480, grocer, 'd', DateTime(2026, 11, 20))]);
    final a = alertsFor([card], s).single;
    expect(a.id, 'due-d-2026-12-13');
    expect(a.title, 'Otherbank Flat bill due in 2 days');
    expect(a.body, 'Due on 13 Dec. Clutch tracked ₹12,480 on it last cycle.');
    expect(a.deepLink, '/cards/d');
  });

  test('no bill alert 19 days out', () {
    final alerts = alertsFor([
      flat(billingDay: 10, dueDay: 30),
    ], const TrackerState());
    expect(alerts.where((a) => a.kind == AlertKind.dueDate), isEmpty);
  });

  test('milestone within 25%: ₹30,000 left', () {
    final s = history([paid(120000, grocer, 'cb', DateTime(2026, 10, 5))]);
    final a = alertsFor(
      [cashback()],
      s,
      c: catalogue((j) => j['changes'] = []),
    ).where((a) => a.kind == AlertKind.milestoneClose).single;
    expect(a.title, '₹30,000 to your Testbank Cashback milestone');
    expect(a.body, '₹30,000 more by 31 Dec unlocks ₹1,000 voucher.');
  });

  test('cap at 85%: ₹850 of ₹1,000', () {
    final s = history([paid(17000, amazon, 'cb', DateTime(2026, 12, 11, 9))]);
    final a = alertsFor([
      cashback(),
    ], s).where((a) => a.kind == AlertKind.capNearlyUsed).single;
    expect(
      a.body,
      '5% on Amazon and Swiggy: ₹850 of ₹1,000 used. Resets 11 Jan.',
    );
  });

  test('announced bank change on a held card', () {
    final a = alertsFor(
      [cashback()],
      const TrackerState(),
    ).where((a) => a.kind == AlertKind.bankChange).single;
    expect(a.id, 'change-testbank-cashback-2027-01');
    expect(a.deepLink, '/bank-change/testbank-cashback-2027-01');
    expect(
      a.body,
      'Amazon and Swiggy cashback drops from 5% to 3% from 1 Jan.',
    );
  });

  test('1,200 points expiring in 20 days, worth ₹300', () {
    final s = TrackerState(
      expiringPoints: [
        PointsLot(
          cardId: 'rp',
          points: 1200,
          expiresOn: DateTime(2026, 12, 31),
        ),
      ],
    );
    final a = alertsFor([
      rupayPoints(),
    ], s).where((a) => a.kind == AlertKind.pointsExpiring).single;
    expect(a.title, '1200 Testbank RuPay Points points expire in 20 days');
    expect(a.impactPaisePerYear, rupees(300));
  });
}
