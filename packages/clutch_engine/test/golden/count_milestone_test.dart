import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Amex MRCC-style: 1,000 bonus points (valued here at ₹500) for 4 payments
// of ₹1,500+ in a calendar month. December: 31 days; on 11 Dec, 11 are gone
// (incl. today) and 20 are left.
void main() {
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
  TrackerState prior(int n, {num each = 2000}) => history([
    for (var i = 0; i < n; i++)
      paid(each, grocer, 'cb', DateTime(2026, 12, 1 + i)),
  ]);

  test('parses as a count milestone', () {
    final ms = c.cards.first.milestones.single;
    expect(ms.isCount, isTrue);
    expect(ms.paymentsNeeded, 4);
    expect(ms.minPaymentPaise, rupees(1500));
    expect(ms.spendPaise, 0);
  });

  test('the 4th qualifying payment completes it: full ₹500', () {
    final t = termsFor(cashback(), buy(1500, grocer), s: prior(3), c: c);
    expect(t.milestone, rupees(500));
    expect(t.completesMilestone, isTrue);
  });

  test('a payment under ₹1,500 earns no milestone value', () {
    expect(
      termsFor(cashback(), buy(1499, grocer), s: prior(3), c: c).milestone,
      0,
    );
  });

  test('payments under ₹1,500 earlier in the month do not count', () {
    final t = termsFor(
      cashback(),
      buy(1500, grocer),
      s: prior(3, each: 1000),
      c: c,
    );
    expect(t.completesMilestone, isFalse);
  });

  test('on pace: ₹500 × 1/4 × 1 = ₹125', () {
    // 2 in 11 days → 2 × 31 / 11 = 5.6 projected ≥ 4: chance 1.
    expect(
      termsFor(cashback(), buy(2000, grocer), s: prior(2), c: c).milestone,
      rupees(125),
    );
  });

  test('status: 2 of 4 payments of ₹1,500+, ends 31 Dec', () {
    final ms = milestoneStatuses(
      cashback(),
      prior(2),
      c,
      now,
    ).singleWhere((m) => m.paymentsNeeded != null);
    expect(ms.paymentsDone, 2);
    expect(ms.paymentsNeeded, 4);
    expect(ms.minPaymentPaise, rupees(1500));
    expect(ms.spentPaise, 0);
    expect(ms.weeklyNeededPaise, isNull);
    expect(ms.endsOn, DateTime(2026, 12, 31));
    expect(ms.onTrack, isTrue);
  });

  test('alert when one payment is left', () {
    final a = dueAlerts(
      prior(3),
      Wallet(cards: [cashback()]),
      c,
      now,
    ).where((a) => a.kind == AlertKind.milestoneClose).single;
    expect(a.title, 'One more ₹1,500+ payment on your ${cashback().label}');
    expect(
      dueAlerts(
        prior(2),
        Wallet(cards: [cashback()]),
        c,
        now,
      ).where((a) => a.kind == AlertKind.milestoneClose),
      isEmpty,
    );
  });
}
