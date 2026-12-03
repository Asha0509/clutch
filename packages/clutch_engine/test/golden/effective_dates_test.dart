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
    j['changes'] = <Object>[]; // the version itself is the announcement here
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

  test('a version starting soon is a priced rule change (alert source)', () {
    final w = Wallet(cards: [cashback()]);
    final s = history([paid(1000, amazon, 'cb', DateTime(2026, 12, 1))]);
    final ch = priceChanges(c, c, s, w, DateTime(2026, 12, 10));
    expect(ch.map((x) => x.id), ['testbank-cashback-2027-01-01']);
    // ₹1,000 in 90 days earned 5%, now 3%: ₹20 less × 365/90 = ₹81.11 a year.
    expect(ch.single.impactPaisePerYear, 2000 * 365 ~/ 90);
    expect(ch.single.effectiveOn, DateTime(2027, 1, 1));
  });

  test('more than 60 days ahead: no alert yet', () {
    final w = Wallet(cards: [cashback()]);
    expect(
      priceChanges(c, c, const TrackerState(), w, DateTime(2026, 10, 1)),
      isEmpty,
    );
  });

  test('the bank\'s own changes entry for that date wins (no duplicate)', () {
    final w = Wallet(cards: [cashback()]);
    final announced = catalogue(); // has testbank-cashback-2027-01, 1 Jan 2027
    final both = Catalogue(
      version: c.version,
      generatedAt: c.generatedAt,
      mccCategories: c.mccCategories,
      upiCreditBlockedMccs: c.upiCreditBlockedMccs,
      merchants: c.merchants,
      cards: c.cards,
      offers: c.offers,
      changes: announced.changes,
    );
    final ids = priceChanges(
      both,
      both,
      const TrackerState(),
      w,
      DateTime(2026, 12, 10),
    ).map((x) => x.id);
    expect(ids, isNot(contains('testbank-cashback-2027-01-01')));
  });
}
