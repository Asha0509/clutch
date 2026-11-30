import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'tracker.dart';
import 'types.dart';

String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
String _key(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Alerts due on [now]. Ids are stable, so the app can drop ones already shown.
///
/// - bill due in 3 days or less
/// - renewal fee within 45 days, with the spend left to waive it
/// - milestone within 25% of its target
/// - capped rewards at 80% or more
/// - points expiring within 30 days (only when the user entered an expiry)
/// - announced bank changes on cards the user holds
List<ClutchAlert> dueAlerts(
  TrackerState s,
  Wallet w,
  Catalogue c,
  DateTime now,
) {
  final today = dateOnly(now);
  final alerts = <ClutchAlert>[];
  for (final card in w.cards) {
    final rules = c.card(card.catalogueCardId);

    // Bills: the most recent statement's due date.
    final lastClose = statementCycle(
      today,
      card.billingDay,
    ).start.subtract(const Duration(days: 1));
    final due = dueDateFor(lastClose, card);
    final daysToDue = daysBetween(today, due);
    if (daysToDue >= 0 && daysToDue <= 3) {
      final cycle = statementCycle(lastClose, card.billingDay);
      final tracked = spendIn(s, card.id, cycle, cycle.end);
      alerts.add(
        ClutchAlert(
          id: 'due-${card.id}-${_key(due)}',
          kind: AlertKind.dueDate,
          title: daysToDue == 0
              ? '${card.label} bill due today'
              : '${card.label} bill due in $daysToDue ${daysToDue == 1 ? 'day' : 'days'}',
          body: tracked > 0
              ? 'Due on ${_date(due)}. Clutch tracked ${formatRupees(tracked)} on it last cycle.'
              : 'Due on ${_date(due)}.',
          actionLabel: 'View card',
          deepLink: '/cards/${card.id}',
          createdAt: now,
        ),
      );
    }
    if (rules == null) continue;

    // Renewal fee.
    final fee = rules.fee.annualPaise ?? 0;
    final fy = feeYear(today, card.anniversaryMonth);
    final daysToRenewal = daysBetween(today, fy.end);
    if (fee > 0 && daysToRenewal <= 45) {
      final waiver = rules.fee.waiverSpendPaise;
      final spent = spendIn(
        s,
        card.id,
        fy,
        now,
        excludedMccs: rules.milestoneExcludedMccs,
      );
      final left = waiver == null ? null : waiver - spent;
      if (left == null || left > 0) {
        alerts.add(
          ClutchAlert(
            id: 'renewal-${card.id}-${_key(fy.end)}',
            kind: AlertKind.renewalFee,
            title: '${card.label} renews in $daysToRenewal days',
            body: left == null
                ? 'The ${formatRupees(fee)} annual fee is due on ${_date(fy.end)}.'
                : 'Spend ${formatRupees(left)} more by ${_date(fy.lastDay)} to waive the ${formatRupees(fee)} fee.',
            actionLabel: 'See options',
            deepLink: '/cards/${card.id}/renewal',
            createdAt: now,
            impactPaisePerYear: fee,
          ),
        );
      }
    }

    // Milestones close to done.
    for (final ms in rules.milestones) {
      final range = milestoneRange(ms.period, today, card);
      final spent = spendIn(
        s,
        card.id,
        range,
        now,
        excludedMccs: rules.milestoneExcludedMccs,
      );
      final left = ms.spendPaise - spent;
      if (left > 0 && left * 4 <= ms.spendPaise) {
        alerts.add(
          ClutchAlert(
            id: 'milestone-${card.id}-${ms.id}-${_key(range.start)}',
            kind: AlertKind.milestoneClose,
            title: '${formatRupees(left)} to your ${card.label} milestone',
            body:
                '${formatRupees(left)} more by ${_date(range.lastDay)} unlocks ${ms.label}.',
            actionLabel: 'View card',
            deepLink: '/cards/${card.id}',
            createdAt: now,
            impactPaisePerYear: ms.valuePaise,
          ),
        );
      }
    }

    // Caps nearly used.
    for (final cap in capStatuses(card, s, w, c, now)) {
      if (cap.limitPaise <= 0) continue;
      if (cap.usedPaise * 5 >= cap.limitPaise * 4 &&
          cap.usedPaise < cap.limitPaise) {
        alerts.add(
          ClutchAlert(
            id: 'cap-${card.id}-${cap.label.hashCode}-${_key(cap.resetsOn)}',
            kind: AlertKind.capNearlyUsed,
            title: '${card.label}: cap nearly used',
            body:
                '${cap.label}: ${formatRupees(cap.usedPaise)} of ${formatRupees(cap.limitPaise)} used. Resets ${_date(cap.resetsOn)}.',
            actionLabel: 'View card',
            deepLink: '/cards/${card.id}',
            createdAt: now,
          ),
        );
      }
    }

    // Announced bank changes.
    for (final ch in c.changes.where(
      (ch) => ch.cardId == card.catalogueCardId,
    )) {
      if (daysBetween(ch.effective, today) > 30) continue;
      alerts.add(
        ClutchAlert(
          id: 'change-${ch.id}',
          kind: AlertKind.bankChange,
          title: '${card.bank} is changing ${card.name}',
          body: '${ch.summary} from ${_date(ch.effective)}.',
          actionLabel: 'See what it costs you',
          deepLink: '/bank-change/${ch.id}',
          createdAt: now,
        ),
      );
    }
  }

  // Points expiring.
  for (final lot in s.expiringPoints) {
    final card = w.card(lot.cardId);
    if (card == null) continue;
    final days = daysBetween(today, lot.expiresOn);
    if (days < 0 || days > 30) continue;
    final rules = c.card(card.catalogueCardId);
    final value = rules == null
        ? 0
        : lot.points * pointValue(rules, w.pointRoute);
    alerts.add(
      ClutchAlert(
        id: 'points-${card.id}-${_key(lot.expiresOn)}',
        kind: AlertKind.pointsExpiring,
        title: '${lot.points} ${card.label} points expire in $days days',
        body: value > 0
            ? 'Worth about ${formatRupees(value)}. Use them by ${_date(lot.expiresOn)}.'
            : 'Use them by ${_date(lot.expiresOn)}.',
        actionLabel: 'View card',
        deepLink: '/cards/${card.id}',
        createdAt: now,
        impactPaisePerYear: value > 0 ? value : null,
      ),
    );
  }
  return alerts;
}
