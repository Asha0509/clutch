import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'types.dart';

/// Ranks every way the user can pay for [p], best first.
///
/// Filters first (credit on UPI only for linked RuPay cards paying a merchant
/// outside NPCI's blocked codes; net banking only online), then
/// value = offer + rewards + milestone + fee waiver − fees.
/// Ties: more days to pay (pay-in-full users only), then keep cap room on the
/// card that earns more in the user's frequent categories, then method id.
/// Savings are measured against the default card (0 if it can't be used).
Recommendation recommend(
  Purchase p,
  Wallet w,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  final usable = <Terms>[];
  final blocked = <Terms>[];
  for (final m in _methods(p, w, c)) {
    final t = score(m, p, w, s, c, now);
    t.blocker = _blocker(m, p, c);
    (t.blocker == null ? usable : blocked).add(t);
  }

  final frequent = _frequentCategories(s, now);
  int earnRank(Terms t) =>
      t.method.rules == null ? 0 : _bestRateBp(t.method.rules!, frequent, w);
  int days(Terms t) => _extraDays(t.method, now) ?? 0;
  usable.sort((a, b) {
    final byValue = b.value.compareTo(a.value);
    if (byValue != 0) return byValue;
    final byDays = days(b).compareTo(days(a));
    if (byDays != 0) return byDays;
    final byRank = earnRank(a).compareTo(earnRank(b));
    if (byRank != 0) return byRank;
    return a.method.id.compareTo(b.method.id);
  });

  final defaultCard = w.defaultCard;
  final defaultValue = defaultCard == null
      ? 0
      : usable.where((t) => t.method.id == defaultCard.id).firstOrNull?.value ??
            0;

  final bestTerms = usable.firstOrNull;
  final best = bestTerms == null
      ? _noMethod(p)
      : _option(bestTerms, p, now, defaultValue, whyNot: null);

  final others = [
    for (final t in usable.skip(1))
      _option(t, p, now, defaultValue, whyNot: _whyNot(t, bestTerms!, p, now)),
    for (final t in blocked)
      _option(t, p, now, defaultValue, whyNot: t.blocker),
  ];

  final lowConfidence = p.merchant.mcc == null || p.merchant.confidence < 0.8;
  return Recommendation(
    best: best,
    others: others,
    catalogueVersion: c.version,
    checkedAt: c.generatedAt,
    sources: {
      if (bestTerms?.method.rules != null) bestTerms!.method.rules!.source.url,
      if (bestTerms?.offer != null) bestTerms!.offer!.source.url,
    }.toList(),
    note: lowConfidence && (bestTerms?.rewards ?? 0) > 0
        ? 'Rewards likely: the bank may see a different merchant code.'
        : null,
  );
}

Iterable<Method> _methods(Purchase p, Wallet w, Catalogue c) sync* {
  for (final card in w.cards) {
    yield Method.card(card, c.card(card.catalogueCardId, at: p.at));
  }
  final online =
      p.channel == PayChannel.online || p.channel == PayChannel.netBanking;
  for (final a in w.accounts) {
    if (a.upiEnabled && (p.channel == PayChannel.upiQr || online)) {
      yield Method.account(a, MethodKind.upiFromAccount);
    }
    if (a.hasDebitCard && p.channel != PayChannel.upiQr) {
      final rules = a.debitCatalogueId == null
          ? null
          : c.card(a.debitCatalogueId!, at: p.at);
      yield rules == null
          ? Method.account(a, MethodKind.debitCard)
          : Method.debit(a, rules);
    }
    if (online) yield Method.account(a, MethodKind.netBanking);
  }
}

const _networkNames = {
  CardNetwork.visa: 'Visa',
  CardNetwork.mastercard: 'Mastercard',
  CardNetwork.rupay: 'RuPay',
  CardNetwork.amex: 'Amex',
  CardNetwork.diners: 'Diners',
};

String? _blocker(Method m, Purchase p, Catalogue c) {
  final card = m.card;
  if (card == null || p.channel != PayChannel.upiQr) return null;
  if (p.merchant.isPerson) return "Credit cards can't pay people on UPI";
  if (card.network != CardNetwork.rupay) {
    return "${_networkNames[card.network]} cards can't be used on UPI";
  }
  if (!card.upiLinked) return 'Not linked to a UPI app';
  if (p.merchant.mcc != null &&
      c.upiCreditBlockedMccs.contains(p.merchant.mcc)) {
    return "Credit cards can't be used on UPI for this";
  }
  return null;
}

int? _extraDays(Method m, DateTime now) {
  final card = m.card;
  if (card == null || !card.paysInFull) return null;
  return daysToPay(now, card);
}

/// Top 3 categories by spend in the last 90 days.
Set<SpendCategory> _frequentCategories(TrackerState s, DateTime now) {
  final from = now.subtract(const Duration(days: 90));
  final byCat = <SpendCategory, int>{};
  for (final pay in s.payments) {
    if (pay.at.isBefore(from) || !pay.at.isBefore(now)) continue;
    final cat = pay.purchase.merchant.category;
    byCat[cat] = (byCat[cat] ?? 0) + pay.signedAmountPaise;
  }
  byCat.removeWhere((_, v) => v <= 0);
  final top = byCat.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return top.take(3).map((e) => e.key).toSet();
}

/// The card's best earn rate in [cats], in basis points of value.
int _bestRateBp(CatalogueCard rules, Set<SpendCategory> cats, Wallet w) {
  var best = 0;
  for (final cat in cats) {
    final r = rules.earn
        .where((r) => r.match.isDefault || r.match.categories.contains(cat))
        .firstOrNull;
    if (r == null) continue;
    final bp = r.isPoints
        ? (r.perPaise ?? 0) == 0
              ? 0
              : r.points! * pointValue(rules) * 10000 ~/ r.perPaise!
        : r.rateBp ?? 0;
    if (bp > best) best = bp;
  }
  return best;
}

PayOption _noMethod(Purchase p) => PayOption(
  methodId: 'upi',
  kind: MethodKind.upiFromAccount,
  label: 'Your bank account on UPI',
  valuePaise: 0,
  savedVsDefaultPaise: 0,
  reasonLines: p.merchant.isPerson
      ? const [
          "Credit cards can't pay people on UPI.",
          'Pay from your bank account in any UPI app.',
        ]
      : const ['None of your cards can be used here.'],
);

PayOption _option(
  Terms t,
  Purchase p,
  DateTime now,
  int defaultValue, {
  required String? whyNot,
}) {
  final m = t.method;
  return PayOption(
    methodId: m.id,
    kind: m.kind,
    label: m.label,
    bank: m.bank,
    last4: m.card?.last4,
    valuePaise: t.value,
    savedVsDefaultPaise: t.value - defaultValue,
    reasonLines: _reasons(t, p),
    whyNot: whyNot,
    working: _working(t, p),
    offerLabel: t.offer?.title,
    extraDaysToPay: _extraDays(m, now),
    completesMilestone: t.completesMilestone,
  );
}

List<String> _reasons(Terms t, Purchase p) {
  final e = t.earned;
  final ms = t.milestoneHit;
  final fee = t.method.rules?.fee.annualPaise ?? 0;
  final terms = <(int, String)>[
    if (t.offerValue > 0) (t.offerValue, '${t.offer!.title}.'),
    if (e.total > 0)
      (
        e.total,
        e.zeroReason == ZeroReason.capUsed
            ? e.value > 0
                  ? '${e.rule!.label} until the cap, then base rate.'
                  : '${e.baseRule?.label ?? 'Base rate'} (cap used up).'
            : '${e.rule!.label}.',
      ),
    if (t.milestone > 0)
      (
        t.milestone,
        t.completesMilestone
            ? 'Completes your ${ms!.label} milestone.'
            : 'Counts toward your ${ms!.label} milestone.',
      ),
    if (t.feeWaiver > 0)
      (t.feeWaiver, 'Counts toward waiving the ${formatRupees(fee)} fee.'),
    if (t.fuelWaiver > 0) (t.fuelWaiver, 'Fuel surcharge waived.'),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  // Money off the price now is named before anything that comes later.
  if (t.offerValue > 0 && t.offer!.isInstant) {
    final i = terms.indexWhere((x) => x.$2 == '${t.offer!.title}.');
    terms.insert(0, terms.removeAt(i));
  }
  final lines = terms.take(2).map((x) => x.$2).toList();
  if (lines.length < 2 && t.fees > 0) {
    lines.add('Includes ${t.feeLines.first.label.toLowerCase()}.');
  }
  if (lines.isEmpty) lines.add(_zeroText(t, p) ?? 'No rewards or offers here.');
  return lines;
}

String? _zeroText(Terms t, Purchase p) => switch (t.earned.zeroReason) {
  ZeroReason.mccExcluded =>
    '${_categoryName(p.merchant.category)} earns no rewards on this card',
  ZeroReason.underMinimum =>
    'Under the ${formatRupees(t.method.rules!.minTxnPaise!)} minimum to earn',
  ZeroReason.capUsed =>
    '${pctOrLabel(t.earned.rule!)} cap used up this ${_periodWord(t.earned.capPeriod!)}',
  ZeroReason.cycleMinimum =>
    'Earns only after ${formatRupees(t.method.rules!.minCycleSpendPaise!)} spend this cycle',
  null => null,
};

String pctOrLabel(EarnRule r) =>
    r.rateBp != null ? pctLabel(r.rateBp!) : 'Bonus points';

String _periodWord(CapPeriod p) => switch (p) {
  CapPeriod.statementCycle => 'cycle',
  CapPeriod.calendarMonth => 'month',
  CapPeriod.quarter => 'quarter',
  CapPeriod.year => 'year',
  CapPeriod.perTransaction => 'payment',
};

String _categoryName(SpendCategory c) =>
    '${c.name[0].toUpperCase()}${c.name.substring(1)}';

/// The first reason a method lost, in a fixed order.
String _whyNot(Terms t, Terms best, Purchase p, DateTime now) {
  final zero = _zeroText(t, p);
  if (zero != null) return zero;
  if (best.offerValue > 0 && t.offerValue == 0) return 'No offer here';
  final gap = best.value - t.value;
  if (gap > 0) return 'Earns ${formatRupees(gap)} less here';
  final bestDays = _extraDays(best.method, now) ?? 0;
  final days = _extraDays(t.method, now) ?? 0;
  if (bestDays > days) return 'Same value, fewer days to pay';
  return 'Same value; keeping its cap room for later';
}

List<WorkingLine> _working(Terms t, Purchase p) {
  final e = t.earned;
  final pv = t.pointPaise;
  String? pointsNote(EarnRule r, int value) => r.isPoints && pv > 0
      ? '${value ~/ pv} points × ${formatRupees(pv, showPaise: true)}'
      : null;
  return [
    if (t.offerValue > 0)
      WorkingLine(label: t.offer!.title, amountPaise: t.offerValue),
    if (e.rule != null && (e.value > 0 || e.baseValue == 0))
      WorkingLine(
        label: e.rule!.label,
        amountPaise: e.value,
        note: e.zeroReason == ZeroReason.capUsed
            ? 'Up to the cap'
            : pointsNote(e.rule!, e.value),
      ),
    if (e.baseRule != null && e.baseValue > 0)
      WorkingLine(
        label: '${e.baseRule!.label} (over the cap)',
        amountPaise: e.baseValue,
        note: pointsNote(e.baseRule!, e.baseValue),
      ),
    if (e.rule == null && e.zeroReason != null)
      WorkingLine(label: 'Rewards', amountPaise: 0, note: _zeroText(t, p)),
    if (t.milestone > 0)
      WorkingLine(
        label: 'Milestone: ${t.milestoneHit!.label}',
        amountPaise: t.milestone,
        note: t.completesMilestone
            ? 'This payment crosses it'
            : 'Share of it, at your current pace',
      ),
    if (t.feeWaiver > 0)
      WorkingLine(
        label: 'Toward waiving the annual fee',
        amountPaise: t.feeWaiver,
        note: t.feeWaiver == t.method.rules!.fee.annualPaise
            ? 'This payment reaches the waiver'
            : 'Share of it, at your current pace',
      ),
    ...t.feeLines,
    if (t.fuelWaiver > 0)
      WorkingLine(label: 'Fuel surcharge waiver', amountPaise: t.fuelWaiver),
  ];
}
