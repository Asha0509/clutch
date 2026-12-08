import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'score.dart';
import 'tracker.dart';
import 'types.dart';

/// Prices rule changes for the cards the user holds, in ₹ a year for *their*
/// spending: the last 90 days re-scored under the old and new rules, × 365/90.
///
/// Two sources of change:
/// - a card whose rules differ between [before] and [after];
/// - an announced change in `after.changes` not in [before] (applied to the
///   card's current rules for pricing).
/// impactPaisePerYear > 0 means it costs the user money.
List<BankChange> priceChanges(
  Catalogue before,
  Catalogue after,
  TrackerState s,
  Wallet w,
  DateTime now,
) {
  final out = <BankChange>[];
  final known = before.changes.map((c) => c.id).toSet();
  for (final card in w.cards) {
    final oldRules = before.card(card.catalogueCardId);
    final newRules = after.card(card.catalogueCardId);
    if (oldRules == null || newRules == null) continue;

    final diffs = ruleDiffs(oldRules, newRules);
    if (diffs.isNotEmpty) {
      out.add(
        _price(
          id: '${newRules.id}-${after.version}',
          card: card,
          oldRules: oldRules,
          newRules: newRules,
          headline: '${card.label}: the bank changed its rules',
          diffs: diffs,
          effectiveOn: after.generatedAt,
          source: newRules.source,
          s: s,
          w: w,
          c: after,
          now: now,
        ),
      );
    }

    // Dated versions: a new version starting within 30 days back or 60 ahead,
    // unless the bank's announcement (a `changes` entry) already covers it.
    for (final v in after.cards) {
      final start = v.effectiveFrom;
      if (v.id != newRules.id || start == null) continue;
      final days = daysBetween(dateOnly(now), start);
      if (days < -30 || days > 60) continue;
      if (after.changes.any(
        (ch) => ch.cardId == v.id && dateOnly(ch.effective) == start,
      )) {
        continue;
      }
      final prior = after.card(
        v.id,
        at: start.subtract(const Duration(days: 1)),
      );
      if (prior == null || identical(prior, v)) continue;
      final vDiffs = ruleDiffs(prior, v);
      if (vDiffs.isEmpty) continue;
      out.add(
        _price(
          id: '${v.id}-${start.toIso8601String().substring(0, 10)}',
          card: card,
          oldRules: prior,
          newRules: v,
          headline:
              '${card.label}: new rules from ${start.day}/${start.month}/${start.year}',
          diffs: vDiffs,
          effectiveOn: start,
          source: v.source,
          s: s,
          w: w,
          c: after,
          now: now,
        ),
      );
    }

    for (final ch in after.changes) {
      if (ch.cardId != newRules.id || known.contains(ch.id)) continue;
      final patched = applyChange(newRules, ch);
      out.add(
        _price(
          id: ch.id,
          card: card,
          oldRules: newRules,
          newRules: patched ?? newRules,
          headline: ch.summary,
          diffs: [
            RuleDiff(
              label: _fieldLabel(newRules, ch.field),
              before: _fmt(ch.field, ch.from),
              after: _fmt(ch.field, ch.to),
            ),
          ],
          effectiveOn: ch.effective,
          source: ch.source,
          s: s,
          w: w,
          c: after,
          now: now,
        ),
      );
    }
  }
  return out;
}

BankChange _price({
  required String id,
  required UserCard card,
  required CatalogueCard oldRules,
  required CatalogueCard newRules,
  required String headline,
  required List<RuleDiff> diffs,
  required DateTime effectiveOn,
  required SourceRef source,
  required TrackerState s,
  required Wallet w,
  required Catalogue c,
  required DateTime now,
}) {
  final from = now.subtract(const Duration(days: 90));
  final recent = s.payments
      .where((p) => !p.at.isBefore(from) && p.at.isBefore(now))
      .toList();
  final mine = recent.where((p) => p.methodId == card.id).toList();

  final oldValue = _rewards(mine, card, oldRules, s, w, c);
  final newValue = _rewards(mine, card, newRules, s, w, c);
  final feeDelta =
      (newRules.fee.annualPaise ?? 0) - (oldRules.fee.annualPaise ?? 0);
  final impact = (oldValue - newValue) * 365 ~/ 90 + feeDelta;

  // Spend that earns differently under the new rules.
  final affected = mine
      .where(
        (p) =>
            _rewards([p], card, oldRules, s, w, c) !=
            _rewards([p], card, newRules, s, w, c),
      )
      .toList();
  final affectedSpend = affected.fold(0, (a, p) => a + p.purchase.amountPaise);

  final actions = <ChangeAction>[];
  if (affected.isNotEmpty) {
    // The best other card the user holds for the affected spend.
    UserCard? bestAlt;
    var bestAltValue = 0;
    for (final alt in w.cards) {
      if (alt.id == card.id) continue;
      final altRules = c.card(alt.catalogueCardId);
      if (altRules == null) continue;
      final v = _rewards(affected, alt, altRules, s, w, c, rescore: true);
      if (v > bestAltValue) {
        bestAlt = alt;
        bestAltValue = v;
      }
    }
    final newOnAffected = _rewards(affected, card, newRules, s, w, c);
    if (bestAlt != null && bestAltValue > newOnAffected) {
      actions.add(
        ChangeAction(
          title: 'Move this spend to ${bestAlt.label}',
          caption: 'A card you already hold',
          savesPaisePerYear: (bestAltValue - newOnAffected) * 365 ~/ 90,
          recommended: true,
        ),
      );
    }
  }
  actions.add(
    ChangeAction(
      title: 'Keep using ${card.label}',
      caption: impact > 0
          ? 'Costs about ${formatRupees(impact)} a year more'
          : 'No extra cost for your spending',
      recommended: actions.isEmpty,
    ),
  );

  return BankChange(
    id: id,
    cardLabel: card.label,
    headline: headline,
    effectiveOn: effectiveOn,
    impactPaisePerYear: impact,
    basis: affectedSpend > 0
        ? 'From your last 90 days: about ${formatRupees(affectedSpend * 30 ~/ 90)} a month on the spend this affects.'
        : 'None of your last 90 days of payments on this card are affected.',
    diffs: diffs,
    actions: actions,
    sourceUrl: source.url,
    verifiedAt: source.verifiedAt,
  );
}

/// Total reward value of [pays] if made on [card] under [rules], in order, with caps.
int _rewards(
  List<ConfirmedPayment> pays,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Wallet w,
  Catalogue c, {
  bool rescore = false,
}) {
  // Re-run the card's own history (or [pays] moved onto it) under [rules].
  final cat = Catalogue(
    version: c.version,
    generatedAt: c.generatedAt,
    merchants: c.merchants,
    cards: [rules],
  );
  final history = rescore
      ? TrackerState(
          payments: [
            ...s.payments.where((p) => p.methodId == card.id),
            for (final p in pays)
              ConfirmedPayment(
                id: 'moved-${p.id}',
                purchase: p.purchase,
                methodId: card.id,
              ),
          ]..sort((a, b) => a.at.compareTo(b.at)),
        )
      : s;
  final ids = rescore ? pays.map((p) => 'moved-${p.id}').toSet() : null;
  var total = 0;
  for (final p in history.forMethod(card.id)) {
    if (ids != null ? !ids.contains(p.id) : !pays.contains(p)) continue;
    // Cards that pay nothing in a cycle below a minimum spend.
    final least = rules.minCycleSpendPaise;
    if (least != null) {
      final cycle = statementCycle(p.at, card.billingDay);
      if (spendIn(history, card.id, cycle, cycle.end) < least) continue;
    }
    total += earnedBy(p, card, rules, history, cat).total;
  }
  return total;
}

/// Human-readable differences between two versions of a card's rules.
List<RuleDiff> ruleDiffs(CatalogueCard a, CatalogueCard b) {
  final out = <RuleDiff>[];
  void cmp(String label, Object? x, Object? y, String Function(Object?) f) {
    if (x != y) out.add(RuleDiff(label: label, before: f(x), after: f(y)));
  }

  String money(Object? v) => v == null ? '—' : formatRupees(v as int);
  String pct(Object? v) => v == null ? '—' : pctLabel(v as int);
  String plain(Object? v) => v?.toString() ?? '—';

  cmp('Annual fee', a.fee.annualPaise, b.fee.annualPaise, money);
  cmp(
    'Spend to waive fee',
    a.fee.waiverSpendPaise,
    b.fee.waiverSpendPaise,
    money,
  );
  cmp('Forex markup', a.forexMarkupBp, b.forexMarkupBp, pct);
  cmp('Minimum to earn', a.minTxnPaise, b.minTxnPaise, money);
  for (var i = 0; i < a.earn.length && i < b.earn.length; i++) {
    final ra = a.earn[i], rb = b.earn[i];
    if (ra.rateBp != rb.rateBp) cmp(ra.label, ra.rateBp, rb.rateBp, pct);
    if (ra.points != rb.points || ra.perPaise != rb.perPaise) {
      out.add(
        RuleDiff(
          label: ra.label,
          before: '${_num(ra.points)} per ${money(ra.perPaise)}',
          after: '${_num(rb.points)} per ${money(rb.perPaise)}',
        ),
      );
    }
  }
  if (a.earn.length != b.earn.length) {
    cmp('Earn rules', a.earn.length, b.earn.length, plain);
  }
  for (final ca in a.caps) {
    final cb = b.cap(ca.id);
    if (cb == null) continue;
    cmp('Cap (${ca.id})', ca.limitPaise, cb.limitPaise, money);
    cmp('Cap (${ca.id}) points', ca.limitPoints, cb.limitPoints, plain);
  }
  for (final ma in a.milestones) {
    final mb = b.milestones.where((m) => m.id == ma.id).firstOrNull;
    if (mb == null) continue;
    cmp('${ma.label}: spend needed', ma.spendPaise, mb.spendPaise, money);
    cmp('${ma.label}: value', ma.valuePaise, mb.valuePaise, money);
  }
  final ea = a.rewardExcludedMccs.toSet(), eb = b.rewardExcludedMccs.toSet();
  if (ea.length != eb.length || !ea.containsAll(eb)) {
    out.add(
      RuleDiff(
        label: 'Codes that earn no rewards',
        before: ea.join(', '),
        after: eb.join(', '),
      ),
    );
  }
  return out;
}

/// The card's rules with an announced change applied, or null if the field
/// isn't one the engine can price.
CatalogueCard? applyChange(CatalogueCard r, CatalogueChange ch) {
  final to = ch.to;
  if (to is! num) return null;
  final m = RegExp(r'^(\w+)(?:\[(\d+)\])?(?:\.(\w+))?$').firstMatch(ch.field);
  if (m == null) return null;
  final list = m[1]!, idx = int.tryParse(m[2] ?? ''), key = m[3];
  final bp = (to * 100).round(); // percent → bp, rupees → paise
  CatalogueCard copy({
    FeeRule? fee,
    List<EarnRule>? earn,
    List<RewardCap>? caps,
    List<Milestone>? milestones,
    int? forexMarkupBp,
    int? minTxnPaise,
    int? minCycleSpendPaise,
  }) => CatalogueCard(
    id: r.id,
    bank: r.bank,
    name: r.name,
    networks: r.networks,
    fee: fee ?? r.fee,
    earn: earn ?? r.earn,
    caps: caps ?? r.caps,
    minTxnPaise: minTxnPaise ?? r.minTxnPaise,
    rewardExcludedMccs: r.rewardExcludedMccs,
    milestoneExcludedMccs: r.milestoneExcludedMccs,
    surcharges: r.surcharges,
    fuelWaiver: r.fuelWaiver,
    milestones: milestones ?? r.milestones,
    benefits: r.benefits,
    pointValuePaise: r.pointValuePaise,
    forexMarkupBp: forexMarkupBp ?? r.forexMarkupBp,
    roundsRewardsDownToRupee: r.roundsRewardsDownToRupee,
    minCycleSpendPaise: minCycleSpendPaise ?? r.minCycleSpendPaise,
    isDebit: r.isDebit,
    effectiveFrom: r.effectiveFrom,
    effectiveTo: r.effectiveTo,
    conditions: r.conditions,
    source: r.source,
  );
  List<T> replaced<T>(List<T> xs, int i, T x) => [
    for (var j = 0; j < xs.length; j++) j == i ? x : xs[j],
  ];

  switch ((list, key)) {
    case ('earn', 'rate_pct' || 'points')
        when idx != null && idx < r.earn.length:
      final e = r.earn[idx];
      return copy(
        earn: replaced(
          r.earn,
          idx,
          EarnRule(
            match: e.match,
            label: e.label,
            rateBp: key == 'rate_pct' ? bp : e.rateBp,
            points: key == 'points' ? to.toDouble() : e.points,
            perPaise: e.perPaise,
            capId: e.capId,
            source: e.source,
            minTxnPaise: e.minTxnPaise,
            ignoresExclusions: e.ignoresExclusions,
            maxTxnPaise: e.maxTxnPaise,
            maxRewardPaise: e.maxRewardPaise,
            pointValuePaise: e.pointValuePaise,
          ),
        ),
      );
    case ('caps', 'limit_inr' || 'limit_points')
        when idx != null && idx < r.caps.length:
      final cp = r.caps[idx];
      return copy(
        caps: replaced(
          r.caps,
          idx,
          RewardCap(
            id: cp.id,
            period: cp.period,
            limitPaise: key == 'limit_inr' ? bp : cp.limitPaise,
            limitPoints: key == 'limit_points' ? to.toInt() : cp.limitPoints,
            source: cp.source,
            limitSpendPaise: cp.limitSpendPaise,
            noRewardsOverCap: cp.noRewardsOverCap,
          ),
        ),
      );
    case ('milestones', 'spend_inr' || 'value_inr')
        when idx != null && idx < r.milestones.length:
      final ms = r.milestones[idx];
      return copy(
        milestones: replaced(
          r.milestones,
          idx,
          Milestone(
            id: ms.id,
            spendPaise: key == 'spend_inr' ? bp : ms.spendPaise,
            period: ms.period,
            label: ms.label,
            valuePaise: key == 'value_inr' ? bp : ms.valuePaise,
            source: ms.source,
            paymentsNeeded: ms.paymentsNeeded,
            minPaymentPaise: ms.minPaymentPaise,
          ),
        ),
      );
    case ('fee', 'annual_inr' || 'waiver_spend_inr' || 'joining_inr'):
      final f = r.fee;
      return copy(
        fee: FeeRule(
          annualPaise: key == 'annual_inr' ? bp : f.annualPaise,
          joiningPaise: key == 'joining_inr' ? bp : f.joiningPaise,
          waiverSpendPaise: key == 'waiver_spend_inr' ? bp : f.waiverSpendPaise,
          source: f.source,
        ),
      );
    case ('forex_markup_pct', null):
      return copy(forexMarkupBp: bp);
    case ('min_txn_inr', null):
      return copy(minTxnPaise: bp);
    case ('min_cycle_spend_inr', null):
      return copy(minCycleSpendPaise: bp);
  }
  return null;
}

String _fieldLabel(CatalogueCard r, String field) {
  final m = RegExp(r'^earn\[(\d+)\]').firstMatch(field);
  final i = m == null ? null : int.parse(m[1]!);
  if (i != null && i < r.earn.length) return r.earn[i].label;
  return field;
}

String _fmt(String field, Object? v) {
  if (v == null) return '—';
  if (v is! num) return v.toString();
  if (field.endsWith('_pct')) return pctLabel((v * 100).round());
  if (field.endsWith('_inr')) return formatRupees((v * 100).round());
  return v.toString();
}

/// 5.0 → '5', 0.7 → '0.7'.
String _num(double? v) => v == null
    ? '—'
    : v == v.truncateToDouble()
    ? v.toInt().toString()
    : v.toString();
