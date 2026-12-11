import 'dart:convert';
import 'dart:io';

import 'package:clutch_contract/clutch_contract.dart';
import 'package:test/test.dart';

void main() {
  final c = Catalogue.fromJson(
    jsonDecode(File('test/fixtures/catalogue_example.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('money becomes paise, percent becomes basis points', () {
    final card = c.card('testbank-cashback')!;
    expect(card.fee.annualPaise, 100000); // ₹1,000
    expect(card.fee.waiverSpendPaise, 10000000); // ₹1,00,000
    expect(card.earn.first.rateBp, 500); // 5%
    expect(card.cap('partners')!.limitPaise, 100000);
    expect(card.forexMarkupBp, 350);
    expect(card.milestones.single.period, MilestonePeriod.quarter);
    expect(card.summary.annualFeePaise, 100000);
  });

  test('points cards: points per spend block and point value in paise', () {
    final card = c.card('testbank-rupay-points')!;
    final dining = card.earn.first;
    expect(dining.points, 10);
    expect(dining.perPaise, 15000);
    expect(dining.match.categories, [SpendCategory.dining]);
    expect(card.pointValuePaise, {'statement_credit': 25, 'travel': 50});
    expect(card.cap('dining')!.limitPoints, 5000);
    expect(card.fuelWaiver!.maxPerCyclePaise, 25000);
    expect(card.pointsExpiryMonths, 24);
    expect(c.card('testbank-cashback')!.pointsExpiryMonths, isNull);
  });

  test('offers, merchants, changes and NPCI list', () {
    final o = c.offers.first;
    expect(o.benefitType, OfferBenefitType.instantPct);
    expect(o.maxPaise, 350000);
    expect(o.limitPeriod, OfferLimitPeriod.month);
    expect(o.channels, [OfferChannel.inStore, OfferChannel.online]);
    expect(c.offers.last.daysOfWeek, [6, 7]);
    expect(c.merchants.first.upiHandles, contains('amazon@'));
    expect(c.mccCategories['6513'], SpendCategory.rent);
    expect(c.upiCreditBlockedMccs, ['6012', '6211']);
    expect(c.changes.single.effective, DateTime(2027));
  });
}
