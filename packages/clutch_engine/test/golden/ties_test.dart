import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  test('equal value: more days to pay wins for pay-in-full users', () {
    // Both Flat 1.5% on ₹1,000 = ₹15.
    // "late": closes on the 10th, due on the 30th → bill for 11 Dec is due 30 Jan: 50 days.
    // "early": closes on the 15th, due on the 5th → due 5 Jan: 25 days.
    final w = Wallet(
      cards: [
        flat(id: 'early', paysInFull: true, billingDay: 15, dueDay: 5),
        flat(id: 'late', paysInFull: true, billingDay: 10, dueDay: 30),
      ],
    );
    final r = recommend(buy(1000, grocer), w, const TrackerState(), cat, now);
    expect(r.best.methodId, 'late');
    expect(r.best.extraDaysToPay, 50);
    expect(r.others.single.extraDaysToPay, 25);
    expect(r.others.single.whyNot, 'Same value, fewer days to pay');
  });

  test('days are ignored for users who carry a balance', () {
    final w = Wallet(
      cards: [
        flat(id: 'b-late', billingDay: 10, dueDay: 30),
        flat(id: 'a-early', billingDay: 15, dueDay: 5),
      ],
    );
    final r = recommend(buy(1000, grocer), w, const TrackerState(), cat, now);
    expect(r.best.methodId, 'a-early'); // falls through to method id
    expect(r.best.extraDaysToPay, isNull);
  });

  test(
    "keeps cap room on the card that earns more in the user's top categories",
    () {
      // X: 5% dining (capped) + 1% else. Y: 1% on everything. Groceries ₹1,000: both ₹10.
      // The user mostly spends on dining, so Y takes the groceries and X keeps its dining cap.
      final c = catalogue((j) {
        j['cards'] = [
          {
            'id': 'x',
            'bank': 'Testbank',
            'name': 'X',
            'networks': ['visa'],
            'earn': [
              {
                'match': {
                  'categories': ['dining'],
                },
                'label': '5% dining',
                'rate_pct': 5,
                'cap_id': 'd',
              },
              {
                'match': {'default': true},
                'label': '1%',
                'rate_pct': 1,
              },
            ],
            'caps': [
              {'id': 'd', 'period': 'calendar_month', 'limit_inr': 500},
            ],
            'source': {
              'url': 'https://example.com/x',
              'verified_at': '2026-11-28',
            },
          },
          {
            'id': 'y',
            'bank': 'Testbank',
            'name': 'Y',
            'networks': ['visa'],
            'earn': [
              {
                'match': {'default': true},
                'label': '1%',
                'rate_pct': 1,
              },
            ],
            'source': {
              'url': 'https://example.com/y',
              'verified_at': '2026-11-28',
            },
          },
        ];
      });
      UserCard card(String id) => UserCard(
        id: id,
        catalogueCardId: id,
        bank: 'Testbank',
        name: id.toUpperCase(),
        last4: '0000',
        network: CardNetwork.visa,
        billingDay: 1,
        dueDay: 20,
        anniversaryMonth: 1,
      );
      final s = history([paid(5000, swiggy, 'y', DateTime(2026, 11, 20))]);
      final r = recommend(
        buy(1000, grocer),
        Wallet(cards: [card('x'), card('y')]),
        s,
        c,
        now,
      );
      expect(r.best.valuePaise, rupees(10));
      expect(r.best.methodId, 'y');
      expect(
        r.others.single.whyNot,
        'Same value; keeping its cap room for later',
      );
    },
  );
}
