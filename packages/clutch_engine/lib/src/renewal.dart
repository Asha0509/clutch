import 'dart:math';

import 'package:clutch_contract/clutch_contract.dart';

import 'new_cards.dart';
import 'periods.dart';
import 'score.dart';
import 'tracker.dart';
import 'types.dart';

/// Days of payments needed before judging a card.
const _enough = 60;

/// Is [card] worth its next annual fee? What it earned above the best of the
/// user's other cards on the same payments, milestones reached and benefits
/// used, against the fee with GST.
///
/// [benefitsUsed]: ₹ value of the benefits they checked in over the last year.
/// [since]: the first payment Clutch knows.
RenewalAdvice? renewalAdvice(
  UserCard card,
  TrackerState s,
  Wallet w,
  Catalogue c,
  DateTime now, {
  required DateTime? since,
  int benefitsUsed = 0,
}) {
  final rules = c.card(card.catalogueCardId, at: now);
  final fee = rules?.fee.annualPaise;
  if (rules == null || fee == null) return null;
  final today = dateOnly(now);
  final year = feeYear(today, card.anniversaryMonth);
  final days = since == null ? 0 : min(365, daysBetween(since, now));
  final from = today.subtract(const Duration(days: 365));

  // Other cards, with the moved payments filling up their caps.
  final others = [
    for (final o in w.cards)
      if (o.id != card.id) o,
  ];
  final moved = [...s.payments];
  final state = TrackerState(payments: moved);
  int value(UserCard on, Purchase p, TrackerState st) {
    final t = score(
      Method.card(on, c.card(on.catalogueCardId, at: p.at)),
      p,
      w,
      st,
      c,
      p.at,
    );
    return t.rewards - t.fees + t.fuelWaiver;
  }

  var extra = 0;
  for (final pay in s.forMethod(card.id).toList()) {
    if (pay.direction != TxnDirection.spend ||
        pay.at.isBefore(from) ||
        pay.at.isAfter(now)) {
      continue;
    }
    var best = 0;
    UserCard? on;
    for (final o in others) {
      final v = value(o, pay.purchase, state);
      if (v > best) (best, on) = (v, o);
    }
    if (on != null) {
      moved.add(
        ConfirmedPayment(
          id: 'moved-${pay.id}',
          purchase: pay.purchase,
          methodId: on.id,
        ),
      );
    }
    extra += max(0, value(card, pay.purchase, s) - best);
  }

  final statuses = milestoneStatuses(card, s, c, now);
  var milestones = 0;
  for (final (i, m) in rules.milestones.indexed) {
    if (statuses[i].isComplete) milestones += m.valuePaise ?? 0;
  }

  final waiver = rules.fee.waiverSpendPaise;
  final left = waiver == null
      ? null
      : max(
          0,
          waiver -
              targetSpend(
                s,
                card,
                MilestonePeriod.feeYear,
                now,
                excludedMccs: rules.milestoneExcludedMccs,
              ),
        );
  final cost = fee == 0 || left == 0 ? 0 : withGst(fee);
  final worth =
      (days == 0 ? 0 : extra * 365 ~/ days) + milestones + benefitsUsed;

  // Could their usual spending, on all methods, still reach the waiver?
  final recentFrom = today.subtract(const Duration(days: 90));
  final recent = s.payments
      .where((p) => !p.at.isBefore(recentFrom) && !p.at.isAfter(now))
      .where(
        (p) => !rules.milestoneExcludedMccs.contains(p.purchase.merchant.mcc),
      )
      .fold(0, (a, p) => a + p.signedAmountPaise);
  final daysLeft = daysBetween(today, year.end);
  final reachable =
      left != null &&
      days > 0 &&
      left <= recent * daysLeft ~/ min(90, max(1, days));

  return RenewalAdvice(
    cardId: card.id,
    verdict: cost == 0
        ? RenewalVerdict.free
        : days < _enough
        ? RenewalVerdict.tooEarly
        : worth >= cost
        ? RenewalVerdict.keep
        : reachable
        ? RenewalVerdict.reachWaiver
        : RenewalVerdict.askOrClose,
    renewsOn: year.end,
    feePaise: cost,
    extraRewardsPaise: days < _enough ? 0 : extra * 365 ~/ days,
    milestonesPaise: milestones,
    benefitsUsedPaise: benefitsUsed,
    leftToWaivePaise: left,
    daysKnown: days,
    daysNeeded: _enough,
  );
}
