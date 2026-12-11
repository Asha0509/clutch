import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

final now = DateTime(2026, 12, 11);
var _n = 0;

Transaction t(
  SpendCategory c,
  int rupees,
  DateTime at, {
  String merchant = 'Shop',
}) => Transaction(
  id: 't${_n++}',
  at: at,
  amountPaise: rupees * 100,
  merchant: merchant,
  category: c,
  methodId: 'm',
);

/// One payment per month from September (Sep, Oct, Nov full) per category.
List<Transaction> months(SpendCategory c, List<int> rupees, {int from = 9}) => [
  for (final (i, r) in rupees.indexed) t(c, r, DateTime(2026, from + i, 2)),
];

void main() {
  const dining = SpendCategory.dining;

  test('learning: 2 of 3 months, no tips yet', () {
    final s = coach(months(dining, [4000, 9000], from: 10), now);
    expect(s.unlocked, isFalse);
    expect(s.monthsLearned, 2);
    expect(s.tips, isEmpty);
  });

  test(
    'last month ₹3,000 above the usual ₹4,000 → cut ₹3,000 a month, ₹36,000 a year',
    () {
      final s = coach(months(dining, [4000, 4000, 7000]), now);
      expect(s.unlocked, isTrue);
      final tip = s.tips.single;
      expect(tip.category, dining);
      expect(tip.usualPaise, 400000);
      expect(tip.cutPerMonthPaise, 300000);
      expect(tip.savePerYearPaise, 3600000);
      expect(tip.monthsAbove, 1);
      expect(tip.id, 'coach-dining-2026-11');
    },
  );

  test('2 of the last 3 months above usual', () {
    final s = coach(
      months(dining, [3000, 3000, 3000, 6000, 3000, 6000], from: 6),
      now,
    );
    final tip = s.tips.single;
    expect(tip.monthsAbove, 2);
    expect(tip.usualPaise, 300000);
    expect(tip.cutPerMonthPaise, 300000);
  });

  test('small or under 20% over: no tip', () {
    expect(
      coach(months(dining, [4000, 4000, 4400]), now).tips,
      isEmpty,
    ); // ₹400
    expect(
      coach(months(dining, [40000, 40000, 46000]), now).tips,
      isEmpty,
    ); // 15%
  });

  test('rent, health, education, insurance and taxes are never tips', () {
    for (final c in [
      SpendCategory.rent,
      SpendCategory.pharmacy,
      SpendCategory.education,
      SpendCategory.insurance,
      SpendCategory.government,
    ]) {
      expect(coach(months(c, [4000, 4000, 9000]), now).tips, isEmpty);
    }
  });

  test('a one-off trip in a category with no usual spend: no tip', () {
    final s = coach([
      ...months(dining, [4000, 4000, 4000]),
      t(SpendCategory.travel, 25000, DateTime(2026, 11, 20)),
    ], now);
    expect(s.tips, isEmpty);
  });

  test('locked while under 80% of spend has a category', () {
    final s = coach([
      ...months(dining, [4000, 4000, 7000]),
      ...months(SpendCategory.other, [20000, 20000, 20000]),
    ], now);
    expect(s.unlocked, isFalse);
    expect(s.categorisedPercent, lessThan(80));
  });

  test(
    'at most 2 tips, biggest first; "not useful" and subscriptions left out',
    () {
      final txns = [
        ...months(dining, [4000, 4000, 7000]),
        ...months(SpendCategory.fashion, [2000, 2000, 9000]),
        ...months(SpendCategory.grocery, [5000, 5000, 6500]),
        ...months(SpendCategory.entertainment, [1000, 1000, 1000]),
        t(
          SpendCategory.entertainment,
          5000,
          DateTime(2026, 11, 5),
          merchant: 'Netflix',
        ),
      ];
      const subs = {'netflix'};
      List<SpendCategory> cats(CoachState s) => [
        for (final x in s.tips) x.category,
      ];
      expect(cats(coach(txns, now, recurring: subs)), [
        SpendCategory.fashion,
        dining,
      ]);
      expect(
        cats(
          coach(txns, now, recurring: subs, notUseful: {SpendCategory.fashion}),
        ),
        [dining, SpendCategory.grocery],
      );
      // Not told Netflix is a subscription: it looks like a spike.
      expect(cats(coach(txns, now)), contains(SpendCategory.entertainment));
    },
  );

  test('the first month counts only if it starts in its first 3 days', () {
    final s = coach([
      t(dining, 4000, DateTime(2026, 9, 15)),
      ...months(dining, [4000, 7000], from: 10),
    ], now);
    expect(s.monthsLearned, 2);
  });
}
