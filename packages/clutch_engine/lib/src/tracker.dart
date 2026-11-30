import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'types.dart';

/// Adds a confirmed payment. Points cards also get the points it earned.
TrackerState applyPayment(
  TrackerState s,
  ConfirmedPayment pay,
  Wallet w,
  Catalogue c,
) {
  final payments = [...s.payments, pay]..sort((a, b) => a.at.compareTo(b.at));
  var balance = s.pointsBalance;
  final card = w.card(pay.methodId);
  final rules = card == null ? null : c.card(card.catalogueCardId);
  if (card != null && rules != null) {
    final points = pointsEarned(pay, card, rules, s, w, c);
    if (points > 0) {
      balance = {...balance, card.id: (balance[card.id] ?? 0) + points};
    }
  }
  return TrackerState(
    payments: payments,
    pointsBalance: balance,
    expiringPoints: s.expiringPoints,
  );
}

/// Rewards a past payment earned, scored against the payments before it.
Earned earnedBy(
  ConfirmedPayment pay,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Wallet w,
  Catalogue c,
) {
  final rule = rules.earn
      .where(
        (r) => ruleMatches(
          r,
          pay.purchase,
          merchantIdOf(c, pay.purchase.merchant),
        ),
      )
      .firstOrNull;
  final cap = rules.cap(rule?.capId);
  return earn(
    rules,
    pay.purchase,
    merchantId: merchantIdOf(c, pay.purchase.merchant),
    capUsedUnits: cap == null
        ? 0
        : capUsed(cap, card, rules, s, c, pay.at, w.pointRoute),
    pointRoute: w.pointRoute,
  );
}

int pointsEarned(
  ConfirmedPayment pay,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Wallet w,
  Catalogue c,
) {
  final e = earnedBy(pay, card, rules, s, w, c);
  final pv = pointValue(rules, w.pointRoute);
  var points = 0;
  if (e.rule?.isPoints ?? false) points += e.units;
  if (e.baseRule?.isPoints ?? false) {
    points += pv == 0 ? 0 : e.baseValue ~/ pv;
  }
  return points;
}

/// Cap use this period for each capped rule on [card].
List<CapStatus> capStatuses(
  UserCard card,
  TrackerState s,
  Wallet w,
  Catalogue c,
  DateTime now,
) {
  final rules = c.card(card.catalogueCardId);
  if (rules == null) return const [];
  final pv = pointValue(rules, w.pointRoute);
  return [
    for (final cap in rules.caps)
      if (cap.period != CapPeriod.perTransaction &&
          (cap.limitPaise ?? cap.limitPoints) != null)
        () {
          final rule = rules.earn.where((r) => r.capId == cap.id).firstOrNull;
          final used = capUsed(cap, card, rules, s, c, now, w.pointRoute);
          final isPoints = cap.limitPoints != null;
          return CapStatus(
            cardId: card.id,
            label: rule?.label ?? 'Rewards cap',
            usedPaise: isPoints ? used * pv : used,
            limitPaise: isPoints ? cap.limitPoints! * pv : cap.limitPaise!,
            resetsOn: capRange(cap.period, now, card).end,
          );
        }(),
  ];
}

/// Milestone and fee-waiver progress for [card].
List<MilestoneStatus> milestoneStatuses(
  UserCard card,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  final rules = c.card(card.catalogueCardId);
  if (rules == null) return const [];
  MilestoneStatus status(String label, int target, DateRange range) {
    final spent = spendIn(
      s,
      card.id,
      range,
      now.add(const Duration(microseconds: 1)),
      excludedMccs: rules.milestoneExcludedMccs,
    );
    final daysLeft = daysBetween(now, range.end);
    final remaining = target - spent;
    final onTrack =
        remaining <= 0 || chanceHalves(spent, target, range, now) == 2;
    return MilestoneStatus(
      cardId: card.id,
      cardLabel: card.label,
      rewardLabel: label,
      spentPaise: spent,
      thresholdPaise: target,
      endsOn: range.lastDay,
      onTrack: onTrack,
      weeklyNeededPaise: onTrack || daysLeft <= 0
          ? null
          : remaining * 7 ~/ daysLeft,
    );
  }

  final fee = rules.fee;
  return [
    for (final ms in rules.milestones)
      status(ms.label, ms.spendPaise, milestoneRange(ms.period, now, card)),
    if ((fee.annualPaise ?? 0) > 0 && (fee.waiverSpendPaise ?? 0) > 0)
      status(
        '${formatRupees(fee.annualPaise!)} annual fee waived',
        fee.waiverSpendPaise!,
        feeYear(now, card.anniversaryMonth),
      ),
  ];
}
