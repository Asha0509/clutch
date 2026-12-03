import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// A debit card with catalogue rules (kind: debit): 1 point per ₹100 at
// ₹0.50 a point, 1% forex markup, fuel surcharge 2.5% with a ₹10 minimum.
void main() {
  final c = catalogue((j) {
    (j['cards'] as List).add({
      'id': 'testbank-debit',
      'kind': 'debit',
      'bank': 'Otherbank',
      'name': 'Debit',
      'networks': ['visa'],
      'earn': [
        {
          'match': {'default': true},
          'label': '1 point per ₹100',
          'points': 1,
          'per_inr': 100,
        },
      ],
      'point_value_inr': {'statement_credit': 0.5},
      'forex_markup_pct': 1,
      'surcharges': [
        {
          'mccs': ['5541'],
          'pct': 2.5,
          'min_inr': 10,
          'label': 'Fuel surcharge',
        },
      ],
      'source': {'url': 'https://example.test', 'verified_at': '2026-12-01'},
    });
  });
  const account = BankAccount(
    id: 'ob',
    bank: 'Otherbank',
    label: 'Otherbank Savings',
    debitCatalogueId: 'testbank-debit',
    upiEnabled: false,
  );
  final debitCard = c.card('testbank-debit')!;
  Terms debit(Purchase p) => score(
    Method.debit(account, debitCard),
    p,
    const Wallet(accounts: [account]),
    const TrackerState(),
    c,
    now,
  );

  test('the catalogue marks it as debit', () {
    expect(debitCard.isDebit, isTrue);
    expect(c.card('testbank-cashback')!.isDebit, isFalse);
  });

  test('₹2,000 at a grocer: 20 points × ₹0.50 = ₹10', () {
    expect(debit(buy(2000, grocer)).rewards, rupees(10));
  });

  test('₹10,000 abroad: 1% markup = ₹100 in fees', () {
    final t = debit(buy(10000, grocer, international: true));
    expect(t.fees, rupees(100));
  });

  test('₹200 of fuel: 2.5% is ₹5, the ₹10 minimum applies', () {
    expect(debit(buy(200, pump)).fees, rupees(10));
  });

  test('₹2,000 of fuel: 2.5% = ₹50', () {
    expect(debit(buy(2000, pump)).fees, rupees(50));
  });

  test('recommend scores it under the account, with no days to pay', () {
    final r = recommend(
      buy(2000, grocer),
      const Wallet(accounts: [account]),
      const TrackerState(),
      c,
      now,
    );
    expect(r.best.kind, MethodKind.debitCard);
    expect(r.best.label, 'Otherbank Savings · debit card');
    expect(r.best.valuePaise, rupees(10));
    expect(r.best.extraDaysToPay, isNull);
  });
}
