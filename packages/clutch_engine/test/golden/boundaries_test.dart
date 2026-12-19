import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Exactly-at-the-line cases. Each was a planted bug (mutation test, 12-19)
// that no other test caught: ">=" turned into ">" changed nothing visible.
void main() {
  List<ClutchAlert> alerts(
    List<UserCard> cards,
    TrackerState s, {
    Catalogue? c,
  }) => dueAlerts(s, Wallet(cards: cards), c ?? cat, now);

  test('offer: exactly the ₹15,000 minimum qualifies: 5% = ₹750', () {
    expect(termsFor(cashback(), buy(15000, croma)).offerValue, rupees(750));
  });

  test('offer once per person: used on another card of the same person', () {
    final s = history([
      paid(
        16000,
        croma,
        'cb2',
        DateTime(2026, 12, 2),
        offerId: 'testbank-croma-dec',
      ),
    ]);
    // Once per card: the other card's use doesn't count.
    expect(
      termsFor(cashback(), buy(20000, croma), s: s).offerValue,
      rupees(1000),
    );
    final perPerson = catalogue((j) {
      final o = (j['offers'] as List).first as Map<String, dynamic>;
      (o['limit'] as Map<String, dynamic>)['per'] = 'user';
    });
    expect(
      termsFor(cashback(), buy(20000, croma), s: s, c: perPerson).offerValue,
      0,
    );
  });

  test('count milestone: earlier payments of exactly ₹1,500 count', () {
    final c = catalogue((j) {
      final card = (j['cards'] as List).first as Map<String, dynamic>;
      card['milestones'] = [
        {
          'id': 'four',
          'payments': {'count': 4, 'min_txn_inr': 1500},
          'period': 'calendar_month',
          'value_inr': 500,
          'label': '1,000 bonus points',
        },
      ];
    });
    final s = history([
      for (var i = 0; i < 3; i++)
        paid(1500, grocer, 'cb', DateTime(2026, 12, 1 + i)),
    ]);
    expect(
      termsFor(cashback(), buy(1500, grocer), s: s, c: c).completesMilestone,
      isTrue,
    );
  });

  test('bill due today is an alert', () {
    final a = alerts([
      flat(billingDay: 5, dueDay: 11),
    ], const TrackerState()).where((a) => a.kind == AlertKind.dueDate).single;
    expect(a.title, endsWith('bill due today'));
  });

  test('milestone alert at exactly 25% left (₹37,500 of ₹1,50,000)', () {
    final s = history([paid(112500, grocer, 'cb', DateTime(2026, 10, 5))]);
    expect(
      alerts(
        [cashback()],
        s,
        c: catalogue((j) => j['changes'] = []),
      ).where((a) => a.kind == AlertKind.milestoneClose),
      hasLength(1),
    );
  });

  test('cap alert at exactly 80% used (₹800 of ₹1,000), none at 79%', () {
    List<ClutchAlert> capAlerts(num spend) => alerts(
      [cashback()],
      history([paid(spend, amazon, 'cb', DateTime(2026, 12, 11, 9))]),
    ).where((a) => a.kind == AlertKind.capNearlyUsed).toList();
    expect(capAlerts(16000), hasLength(1));
    expect(capAlerts(15800), isEmpty);
  });
}
