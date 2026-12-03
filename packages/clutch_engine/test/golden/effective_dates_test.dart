import 'dart:convert';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Cashback changes on 1 Jan 2027: Amazon/Swiggy 5% → 3%. The bank's
// notice becomes a second version of the card with effective_from.
void main() {
  final c = catalogue((j) {
    final cards = j['cards'] as List;
    final old = cards.firstWhere((x) => x['id'] == 'testbank-cashback') as Map;
    old['effective_to'] = '2026-12-31';
    final next = jsonDecode(jsonEncode(old)) as Map<String, dynamic>
      ..remove('effective_to')
      ..['effective_from'] = '2027-01-01';
    final partner = (next['earn'] as List).first as Map;
    partner['rate_pct'] = 3;
    partner['label'] = '3% on Amazon and Swiggy';
    cards.add(next);
  });

  Terms on(DateTime at) => termsFor(
    cashback(),
    buy(1000, amazon, at: at),
    c: c,
    at: at,
  );

  test('31 Dec 2026: old rules, ₹1,000 at Amazon earns 5% = ₹50', () {
    expect(on(DateTime(2026, 12, 31, 20)).rewards, rupees(50));
  });

  test('1 Jan 2027: new version, 3% = ₹30', () {
    expect(on(DateTime(2027, 1, 1, 9)).rewards, rupees(30));
  });

  test('card(id, at:) picks the version in force that day', () {
    expect(
      c.card('testbank-cashback', at: DateTime(2026, 12, 31))!.earn.first.label,
      '5% on Amazon and Swiggy',
    );
    expect(
      c.card('testbank-cashback', at: DateTime(2027, 1, 1))!.earn.first.label,
      '3% on Amazon and Swiggy',
    );
  });

  test('recommend uses the version for the payment date', () {
    final w = Wallet(cards: [cashback()]);
    Recommendation r(DateTime at) =>
        recommend(buy(1000, amazon, at: at), w, const TrackerState(), c, at);
    // The working shows the rule that earned (value also has fee-waiver progress).
    WorkingLine earned(DateTime at) =>
        r(at).best.working.firstWhere((l) => l.label.contains('Amazon'));
    expect(earned(DateTime(2026, 12, 31, 20)).amountPaise, rupees(50));
    expect(earned(DateTime(2027, 1, 2, 9)).amountPaise, rupees(30));
  });

  test('listings show each card once', () {
    final ids = c.currentCards(at: DateTime(2027, 1, 1)).map((x) => x.id);
    expect(ids.where((id) => id == 'testbank-cashback').length, 1);
  });
}
