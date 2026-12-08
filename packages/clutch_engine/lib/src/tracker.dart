import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'types.dart';

/// Rewards a past payment earned, scored against the payments before it.
Earned earnedBy(
  ConfirmedPayment pay,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Catalogue c,
) {
  final rule = matchingRule(
    rules,
    pay.purchase,
    merchantIdOf(c, pay.purchase.merchant),
    conditionsOff: card.conditionsOff,
  );
  final cap = rules.cap(rule?.capId);
  return earn(
    rules,
    pay.purchase,
    merchantId: merchantIdOf(c, pay.purchase.merchant),
    capUsedUnits: cap == null ? 0 : capUsed(cap, card, rules, s, c, pay.at),
    conditionsOff: card.conditionsOff,
  );
}

int pointsEarned(
  ConfirmedPayment pay,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Catalogue c,
) {
  final e = earnedBy(pay, card, rules, s, c);
  final pv = pointValue(rules);
  var points = 0;
  if (e.rule?.isPoints ?? false) points += e.units;
  if (e.baseRule?.isPoints ?? false) {
    points += pv == 0 ? 0 : e.baseValue ~/ pv;
  }
  return points;
}

/// Predicted points per statement cycle vs the change in the statement's
/// points balance. [statements] may be in any order; those without a balance
/// are ignored. A cycle whose balance fell (redeemed or expired points) can't
/// be compared and is skipped.
// ponytail: balance delta, not "points earned" from the PDF; a redemption in a
// cycle that still grew hides inside it. Parse earned points per bank if needed.
PointsAccuracy pointsAccuracy(
  UserCard card,
  List<Statement> statements,
  TrackerState s,
  Catalogue c,
) {
  final st = [
    for (final x in statements)
      if (x.cardId == card.id && x.pointsBalance != null) x,
  ]..sort((a, b) => a.statementDate.compareTo(b.statementDate));
  final cycles = <AccuracyCycle>[];
  for (var i = 1; i < st.length; i++) {
    final from = st[i - 1].statementDate;
    final to = st[i].statementDate;
    final actual = st[i].pointsBalance! - st[i - 1].pointsBalance!;
    if (actual < 0) continue;
    var predicted = 0;
    for (final p in s.forMethod(card.id)) {
      // Whole days: a payment at 3 pm on the statement date is in this cycle.
      final day = dateOnly(p.at);
      if (!day.isAfter(dateOnly(from)) || day.isAfter(dateOnly(to))) continue;
      if (p.direction == TxnDirection.credit) continue;
      final rules = c.card(card.catalogueCardId, at: p.at);
      if (rules == null) continue;
      final pts = pointsEarned(p, card, rules, s, c);
      predicted += p.direction == TxnDirection.spend ? pts : -pts;
    }
    cycles.add(
      AccuracyCycle(
        from: from,
        to: to,
        predictedPoints: predicted,
        statementPoints: actual,
      ),
    );
  }
  return PointsAccuracy(cardId: card.id, cycles: cycles);
}

/// Cap use this period for each capped rule on [card].
List<CapStatus> capStatuses(
  UserCard card,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  final rules = c.card(card.catalogueCardId, at: now);
  if (rules == null) return const [];
  final pv = pointValue(rules);
  return [
    for (final cap in rules.caps)
      if (cap.period != CapPeriod.perTransaction &&
          (cap.limitPaise ?? cap.limitPoints ?? cap.limitSpendPaise) != null)
        () {
          final rule = rules.earn.where((r) => r.capId == cap.id).firstOrNull;
          final used = capUsed(cap, card, rules, s, c, now);
          final isPoints = cap.limitPoints != null;
          return CapStatus(
            cardId: card.id,
            label: rule?.label ?? 'Rewards cap',
            usedPaise: isPoints ? used * pv : used,
            // Spend caps show spend used of the spend limit.
            limitPaise: isPoints
                ? cap.limitPoints! * pv
                : cap.limitPaise ?? cap.limitSpendPaise!,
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
  final rules = c.card(card.catalogueCardId, at: now);
  if (rules == null) return const [];
  MilestoneStatus status(String label, int target, MilestonePeriod period) {
    final range = milestoneRange(period, now, card);
    final spent = targetSpend(
      s,
      card,
      period,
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

  MilestoneStatus countStatus(Milestone ms, DateRange range) {
    final done = paymentsIn(
      s,
      card.id,
      range,
      now.add(const Duration(microseconds: 1)),
      minPaise: ms.minPaymentPaise ?? 0,
      excludedMccs: rules.milestoneExcludedMccs,
    );
    return MilestoneStatus(
      cardId: card.id,
      cardLabel: card.label,
      rewardLabel: ms.label,
      spentPaise: 0,
      thresholdPaise: 0,
      endsOn: range.lastDay,
      onTrack:
          done >= ms.paymentsNeeded! ||
          chanceHalves(done, ms.paymentsNeeded!, range, now) == 2,
      paymentsDone: done,
      paymentsNeeded: ms.paymentsNeeded,
      minPaymentPaise: ms.minPaymentPaise,
    );
  }

  final fee = rules.fee;
  return [
    for (final ms in rules.milestones)
      if (ms.isCount)
        countStatus(ms, milestoneRange(ms.period, now, card))
      else
        status(ms.label, ms.spendPaise, ms.period),
    if ((fee.annualPaise ?? 0) > 0 && (fee.waiverSpendPaise ?? 0) > 0)
      status(
        '${formatRupees(fee.annualPaise!)} annual fee waived',
        fee.waiverSpendPaise!,
        MilestonePeriod.feeYear,
      ),
  ];
}

/// Milestones and fee waivers still to reach on all [cards], the one needing
/// the least more spend first. Those not started yet come last.
List<MilestoneStatus> closestRewards(
  Iterable<UserCard> cards,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  int left(MilestoneStatus m) => m.isCount
      ? m.remainingCount * (m.minPaymentPaise ?? 0)
      : m.remainingPaise;
  return [
    for (final card in cards)
      for (final m in milestoneStatuses(card, s, c, now))
        if (!m.isComplete) m,
  ]..sort((a, b) {
    if ((a.progress > 0) != (b.progress > 0)) return a.progress > 0 ? -1 : 1;
    final byLeft = left(a).compareTo(left(b));
    return byLeft != 0 ? byLeft : a.endsOn.compareTo(b.endsOn);
  });
}

/// The periods worth asking "how much have you spent so far?" about: those
/// with a spend milestone or fee waiver on [card]. Empty when it has none.
List<SpendPeriod> spendPeriodsFor(
  UserCard card,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  final rules = c.card(card.catalogueCardId, at: now);
  if (rules == null) return const [];
  final fee = rules.fee;
  final justAfter = now.add(const Duration(microseconds: 1));
  final out = <SpendPeriod>[];
  for (final period in MilestonePeriod.values) {
    final unlocks = [
      for (final ms in rules.milestones)
        if (!ms.isCount && ms.period == period) ms.label,
      if (period == MilestonePeriod.feeYear &&
          (fee.annualPaise ?? 0) > 0 &&
          (fee.waiverSpendPaise ?? 0) > 0)
        '${formatRupees(fee.annualPaise!)} annual fee waived',
    ];
    if (unlocks.isEmpty) continue;
    final range = milestoneRange(period, now, card);
    out.add(
      SpendPeriod(
        period: period,
        startsOn: range.start,
        endsOn: range.lastDay,
        spentPaise: targetSpend(
          s,
          card,
          period,
          justAfter,
          excludedMccs: rules.milestoneExcludedMccs,
        ),
        unlocks: unlocks,
        enteredOn: spentSoFarFor(s, card, period, now)?.asOf,
      ),
    );
  }
  return out;
}
