import 'dart:math';

import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'types.dart';

/// Days of payments looked at, and the least needed before suggesting a card.
const _window = 90;
const _enough = 60;
const _enoughPayments = 10;

/// A smaller gain isn't worth a new card.
const _worthIt = 50000; // ₹500 a year

/// Banks quote fees before 18% GST.
int _withGst(int paise) => paise * 118 ~/ 100;

/// Cards the user doesn't hold that would have earned more on [spends] than the
/// best of their own cards, as ₹ a year after fees.
///
/// Deliberately low: no offers, milestones or joining gifts, conditions such as
/// Prime count as not met, and a fee is waived only if the spending moved to the
/// card reaches the waiver. [since] is the first payment Clutch knows.
NewCards suggestNewCards(
  List<Purchase> spends,
  Wallet w,
  Catalogue c,
  DateTime now, {
  required DateTime? since,
}) {
  final days = since == null ? 0 : min(_window, daysBetween(since, now));
  final from = dateOnly(now).subtract(const Duration(days: _window));
  final pays = [
    for (final p in spends)
      if (!p.at.isBefore(from) && !p.at.isAfter(now)) p,
  ]..sort((a, b) => a.at.compareTo(b.at));
  if (days < _enough || pays.length < _enoughPayments) {
    return NewCards(daysKnown: days, daysNeeded: _enough);
  }

  // Rewards less fees, with caps as they fill up over the replay.
  int value(Method m, Purchase p, List<ConfirmedPayment> before) {
    final t = score(m, p, w, TrackerState(payments: before), c, p.at);
    return t.rewards - t.fees + t.fuelWaiver;
  }

  final mine = {for (final card in w.cards) card.id: <ConfirmedPayment>[]};
  final best = <int>[];
  for (final p in pays) {
    var top = 0;
    String? on;
    for (final card in w.cards) {
      final v = value(
        Method.card(card, c.card(card.catalogueCardId, at: p.at)),
        p,
        mine[card.id]!,
      );
      if (v > top) (top, on) = (v, card.id);
    }
    best.add(top);
    if (on != null) {
      mine[on]!.add(
        ConfirmedPayment(id: '${best.length}', purchase: p, methodId: on),
      );
    }
  }

  int yearly(int paise) => paise * 365 ~/ days;
  final held = {for (final card in w.cards) card.catalogueCardId};
  final out = <NewCard>[];
  for (final rules in c.currentCards(at: now)) {
    final fee = rules.fee.annualPaise;
    if (rules.isDebit || held.contains(rules.id) || fee == null) continue;
    final trial = UserCard(
      id: 'trial',
      catalogueCardId: rules.id,
      bank: rules.bank,
      name: rules.name,
      last4: '',
      network: rules.networks.firstOrNull ?? CardNetwork.visa,
      billingDay: 1,
      dueDay: 20,
      anniversaryMonth: now.month,
      conditionsOff: {for (final x in rules.conditions) x.id},
    );
    final method = Method.card(trial, rules);
    final moved = <ConfirmedPayment>[];
    final gains = <SpendCategory, int>{};
    for (final (i, p) in pays.indexed) {
      final gain = value(method, p, moved) - best[i];
      if (gain <= 0) continue;
      moved.add(ConfirmedPayment(id: '$i', purchase: p, methodId: trial.id));
      final cat = p.merchant.category;
      gains[cat] = (gains[cat] ?? 0) + gain;
    }
    final spend = yearly(
      moved
          .where(
            (m) =>
                !rules.milestoneExcludedMccs.contains(m.purchase.merchant.mcc),
          )
          .fold(0, (a, m) => a + m.purchase.amountPaise),
    );
    final waiver = rules.fee.waiverSpendPaise;
    final waived = fee > 0 && waiver != null && spend >= waiver;
    final more = yearly(gains.values.fold(0, (a, g) => a + g));
    final cost = waived ? 0 : _withGst(fee);
    if (more - cost < _worthIt) continue;
    out.add(
      NewCard(
        catalogueCardId: rules.id,
        label: '${rules.bank} ${rules.name}',
        morePaisePerYear: more,
        feePaisePerYear: cost,
        feeWaived: waived,
        joiningFeePaise: _withGst(rules.fee.joiningPaise ?? 0),
        bestFor:
            (gains.keys.toList()
                  ..sort((a, b) => gains[b]!.compareTo(gains[a]!)))
                .take(3)
                .toList(),
        sourceUrl: rules.source.url,
        checkedAt: rules.source.verifiedAt,
      ),
    );
  }
  out.sort((a, b) => b.netPaisePerYear.compareTo(a.netPaisePerYear));
  return NewCards(
    cards: out.take(3).toList(),
    daysKnown: days,
    daysNeeded: _enough,
    paymentsChecked: pays.length,
  );
}
