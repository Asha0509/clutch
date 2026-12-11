import 'package:clutch_contract/clutch_contract.dart';

/// Never named as something to cut (SPEC §1.6), and "other" says nothing.
const _neverCut = {
  SpendCategory.rent,
  SpendCategory.insurance,
  SpendCategory.education,
  SpendCategory.pharmacy,
  SpendCategory.government,
  SpendCategory.other,
};

/// Savings coach, rules only (SPEC §1.6). Unlocks with 3 full months of
/// history and at least 80% of their spend categorised, not after a number
/// of days in the app. For each variable category, each of the last 3 full
/// months is compared with the median of the person's other full months (up
/// to 6). A tip when last month, or 2 of the 3, were at least 20% and ₹500
/// above that. At most 2 tips, biggest yearly saving first.
///
/// [recurring]: lower-case names of subscriptions, autopays and EMIs, left out
/// (they have their own checks). [notUseful]: categories the user said "Not
/// useful" to.
CoachState coach(
  Iterable<Transaction> txns,
  DateTime now, {
  Set<String> recurring = const {},
  Set<SpendCategory> notUseful = const {},
}) {
  final kept = [
    for (final t in txns)
      if (!t.excluded && !recurring.contains(t.merchant.toLowerCase())) t,
  ];
  if (kept.isEmpty)
    return const CoachState(monthsLearned: 0, categorisedPercent: 0);
  final first = kept.map((t) => t.at).reduce((a, b) => a.isBefore(b) ? a : b);
  int index(DateTime d) => d.year * 12 + d.month - 1;
  final thisMonth = index(now);
  // The first month counts only if it starts in its first 3 days.
  final firstFull = index(first) + (first.day <= 3 ? 0 : 1);
  final full = [
    for (var m = thisMonth - 1; m >= firstFull && m >= thisMonth - 6; m--) m,
  ]; // newest first
  final totals = <SpendCategory, Map<int, int>>{};
  var spend = 0, known = 0;
  for (final t in kept) {
    final m = index(t.at);
    if (!full.contains(m)) continue;
    (totals[t.category] ??= {})[m] =
        (totals[t.category]![m] ?? 0) + t.signedPaise;
    if (t.direction == TxnDirection.spend && full.take(3).contains(m)) {
      spend += t.amountPaise;
      if (t.category != SpendCategory.other) known += t.amountPaise;
    }
  }
  final pct = spend == 0 ? 0 : known * 100 ~/ spend;
  final state = CoachState(
    monthsLearned: full.length.clamp(0, 3),
    categorisedPercent: pct,
  );
  if (!state.unlocked) return state;

  final tips = <CoachTip>[];
  final last = full.first;
  for (final e in totals.entries) {
    if (_neverCut.contains(e.key) || notUseful.contains(e.key)) continue;
    int at(int m) => e.value[m] ?? 0;
    final above = <int, int>{}; // month → usual it beat
    for (final m in full.take(3)) {
      final others = [
        for (final o in full)
          if (o != m) at(o),
      ]..sort();
      final usual = others[others.length ~/ 2];
      final over = at(m) - usual;
      // A regular category (usual ₹500+), not a one-off trip or purchase.
      if (usual >= 50000 && over >= 50000 && over * 5 >= usual) {
        above[m] = usual;
      }
    }
    if (!above.containsKey(last) && above.length < 2) continue;
    final usual = above.values.reduce((a, b) => a + b) ~/ above.length;
    final recent = above.keys.map(at).reduce((a, b) => a + b) ~/ above.length;
    final lastDay = DateTime(last ~/ 12, last % 12 + 1);
    tips.add(
      CoachTip(
        id: 'coach-${e.key.name}-${lastDay.year}-${lastDay.month}',
        category: e.key,
        usualPaise: usual,
        recentPaise: recent,
        cutPerMonthPaise: recent - usual,
        monthsAbove: above.length,
      ),
    );
  }
  tips.sort((a, b) => b.cutPerMonthPaise.compareTo(a.cutPerMonthPaise));
  return CoachState(
    tips: tips.take(2).toList(),
    monthsLearned: state.monthsLearned,
    categorisedPercent: pct,
  );
}
