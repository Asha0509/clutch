// Credit limit in use: 30% or more of the limit → one alert per card a month.
import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

const _card = UserCard(
  id: 'hd',
  catalogueCardId: 'x',
  bank: 'HDFC Bank',
  name: 'Millennia',
  last4: '1111',
  network: CardNetwork.visa,
  billingDay: 3,
  dueDay: 23,
  anniversaryMonth: 3,
);
final _now = DateTime(2026, 12, 10);

ClutchAlert? _at(int usedRupees, {int days = 1}) => limitAlert(
  card: _card,
  limitPaise: rupees(100000),
  usedPaise: rupees(usedRupees),
  asOf: _now.subtract(Duration(days: days)),
  now: _now,
);

void main() {
  test('₹45,000 of ₹1,00,000 = 45%', () {
    final a = _at(45000)!;
    expect(a.title, 'HDFC Bank Millennia: 45% of the limit in use');
    expect(a.body, startsWith('₹45,000 of your ₹1,00,000 limit, as of 9 Dec.'));
    expect(a.id, 'limit-hd-2026-12');
  });
  test('below 30% → no alert; exactly 30% → alert', () {
    expect(_at(29999), isNull);
    expect(_at(30000), isNotNull);
  });
  test('a reading over 35 days old → no alert', () {
    expect(_at(90000, days: 36), isNull);
  });
}
