import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';

const _cadenceDays = {
  Cadence.weekly: 7,
  Cadence.monthly: 30,
  Cadence.quarterly: 91,
  Cadence.yearly: 365,
};

/// Subscriptions from transaction history: the same merchant, a similar
/// amount (±15% of the median), and a steady weekly / monthly / quarterly /
/// yearly rhythm, last charged recently enough to still be running.
List<Subscription> detectSubscriptions(List<Transaction> txns, DateTime now) {
  final byMerchant = <String, List<Transaction>>{};
  for (final t in txns) {
    if (t.excluded || t.direction != TxnDirection.spend) continue;
    byMerchant.putIfAbsent(t.merchant, () => []).add(t);
  }
  final out = <Subscription>[];
  for (final e in byMerchant.entries) {
    final charges = e.value..sort((a, b) => a.at.compareTo(b.at));
    if (charges.length < 2) continue;
    final amounts = charges.map((t) => t.amountPaise).toList()..sort();
    final median = amounts[amounts.length ~/ 2];
    if (charges.any(
      (t) => (t.amountPaise - median).abs() * 100 > median * 15,
    )) {
      continue;
    }
    final gaps = [
      for (var i = 1; i < charges.length; i++)
        daysBetween(charges[i - 1].at, charges[i].at),
    ];
    final cadence = _cadenceOf(gaps);
    if (cadence == null) continue;
    if (cadence == Cadence.weekly && charges.length < 3) continue;
    final days = _cadenceDays[cadence]!;
    final last = charges.last;
    // Still running: last charge within 1.5 cycles.
    if (daysBetween(last.at, now) * 2 > days * 3) continue;
    out.add(
      Subscription(
        id: 'sub-${e.key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
        merchant: e.key,
        amountPaise: last.amountPaise,
        cadence: cadence,
        nextChargeOn: dateOnly(last.at).add(Duration(days: days)),
        lastChargedOn: last.at,
        methodId: last.methodId,
        category: last.category,
      ),
    );
  }
  out.sort((a, b) => a.nextChargeOn.compareTo(b.nextChargeOn));
  return out;
}

/// Every gap within ±20% of one cadence.
Cadence? _cadenceOf(List<int> gaps) {
  for (final c in Cadence.values) {
    final d = _cadenceDays[c]!;
    if (gaps.every((g) => (g - d).abs() * 5 <= d)) return c;
  }
  return null;
}
