import 'package:clutch_contract/clutch_contract.dart';

/// Categories that are the same commitment every month or year.
const _fixedCategories = {
  SpendCategory.rent,
  SpendCategory.insurance,
  SpendCategory.education,
};

/// Splits [txns] (one period, excluded ones already left out) into fixed and
/// variable. Every payment lands on exactly one side; refunds come off the side
/// of their merchant.
///
/// [recurring]: lower-case names of subscriptions, autopay payees and EMIs.
/// [chosen]: the user's own choice per lower-case merchant; it wins.
({int fixed, int variable, List<MerchantTotal> fixedMerchants}) splitFixed(
  Iterable<Transaction> txns, {
  required Set<String> recurring,
  Map<String, bool> chosen = const {},
}) {
  var fixed = 0, variable = 0;
  final merchants = <String, (int, int)>{};
  for (final t in txns) {
    final key = t.merchant.toLowerCase();
    final isFixed =
        chosen[key] ??
        (_fixedCategories.contains(t.category) || recurring.contains(key));
    if (!isFixed) {
      variable += t.signedPaise;
      continue;
    }
    fixed += t.signedPaise;
    if (t.direction == TxnDirection.spend) {
      final m = merchants[t.merchant] ?? (0, 0);
      merchants[t.merchant] = (m.$1 + t.amountPaise, m.$2 + 1);
    }
  }
  return (
    fixed: fixed,
    variable: variable,
    fixedMerchants: [
      for (final e in merchants.entries)
        MerchantTotal(
          merchant: e.key,
          totalPaise: e.value.$1,
          count: e.value.$2,
        ),
    ]..sort((a, b) => b.totalPaise.compareTo(a.totalPaise)),
  );
}
