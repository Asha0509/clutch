import 'dart:math';

import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'types.dart';
import 'upi.dart';

/// Fuel MCCs that fuel-surcharge waivers apply to.
const fuelMccs = {'5541', '5542', '5983'};

/// A way to pay: a card the user holds, or an account used as UPI / debit / net banking.
class Method {
  Method.card(UserCard this.card, this.rules)
    : account = null,
      kind = MethodKind.creditCard,
      id = card.id;
  Method.account(BankAccount this.account, this.kind)
    : card = null,
      rules = null,
      id = accountMethodId(account, kind);

  /// A debit card with catalogue rules: scored like a card (fees, forex,
  /// points, caps), tracked under its method id, never "days to pay".
  Method.debit(BankAccount this.account, CatalogueCard this.rules)
    : kind = MethodKind.debitCard,
      id = accountMethodId(account, MethodKind.debitCard),
      card = UserCard(
        id: accountMethodId(account, MethodKind.debitCard),
        catalogueCardId: rules.id,
        bank: account.bank,
        name: rules.name,
        last4: account.debitLast4 ?? '',
        network:
            account.debitNetwork ??
            rules.networks.firstOrNull ??
            CardNetwork.visa,
        billingDay: 1, // ponytail: calendar-month periods for debit caps
        dueDay: 1,
        anniversaryMonth: 1,
        paysInFull: false,
      );

  final String id;
  final MethodKind kind;
  final UserCard? card;
  final CatalogueCard? rules;
  final BankAccount? account;

  String get bank => card?.bank ?? account!.bank;

  String get label => switch (kind) {
    MethodKind.creditCard => card!.label,
    MethodKind.upiFromAccount => '${account!.label} · UPI',
    MethodKind.debitCard => '${account!.label} · debit card',
    MethodKind.netBanking => '${account!.label} · net banking',
  };
}

/// Why a card earned nothing extra.
enum ZeroReason { mccExcluded, underMinimum, capUsed, cycleMinimum }

/// Reward units earned: paise for cashback rules, points for points rules.
class Earned {
  const Earned({
    this.rule,
    this.units = 0,
    this.value = 0,
    this.cappedUnits = 0,
    this.baseRule,
    this.baseValue = 0,
    this.zeroReason,
    this.capPeriod,
  });

  /// The rule that matched; null when nothing was earned.
  final EarnRule? rule;

  /// Units earned under [rule] (counted against its cap).
  final int units;

  /// ₹ value of [units], in paise.
  final int value;

  /// Units under [rule] that went to its cap (equal to [units] if capped).
  final int cappedUnits;

  /// The base rule that earned on the part over the cap.
  final EarnRule? baseRule;
  final int baseValue;
  final ZeroReason? zeroReason;
  final CapPeriod? capPeriod;

  int get total => value + baseValue;
}

/// ₹ per point when redeemed as statement credit (else the first route the bank lists).
int pointValue(CatalogueCard c) =>
    c.pointValuePaise['statement_credit'] ??
    c.pointValuePaise.values.firstOrNull ??
    0;

int ruleUnits(EarnRule r, int amountPaise) => r.isPoints
    ? (r.perPaise == null || r.perPaise == 0
          ? 0
          // Whole points per payment; the epsilon keeps 0.29 × 100 at 29.
          : (amountPaise ~/ r.perPaise! * r.points! + 1e-9).floor())
    : amountPaise * (r.rateBp ?? 0) ~/ 10000;

int unitValue(EarnRule r, int units, int pointValuePaise) =>
    r.isPoints ? units * (r.pointValuePaise ?? pointValuePaise) : units;

/// Cashback in whole rupees, rounded down, for banks that credit it that way.
int _rounded(CatalogueCard c, EarnRule r, int units) =>
    c.roundsRewardsDownToRupee && !r.isPoints ? units ~/ 100 * 100 : units;

bool _channelMatches(List<PayChannel> channels, PayChannel ch) =>
    channels.isEmpty ||
    channels.contains(ch) ||
    (ch == PayChannel.netBanking && channels.contains(PayChannel.online));

/// The earn rule that applies: first match whose own minimum is met.
EarnRule? matchingRule(
  CatalogueCard c,
  Purchase p,
  String? merchantId, {
  Set<SpendCategory> topCategories = const {},
  Set<String> conditionsOff = const {},
}) => c.earn
    .where(
      (r) =>
          ruleMatches(
            r,
            p,
            merchantId,
            topCategories: topCategories,
            conditionsOff: conditionsOff,
          ) &&
          p.amountPaise >= (r.minTxnPaise ?? 0) &&
          (r.maxTxnPaise == null || p.amountPaise <= r.maxTxnPaise!),
    )
    .firstOrNull;

bool ruleMatches(
  EarnRule r,
  Purchase p,
  String? merchantId, {
  Set<SpendCategory> topCategories = const {},
  Set<String> conditionsOff = const {},
}) {
  final m = r.match;
  // e.g. ICICI Amazon Pay's Prime-only 5% for a holder who isn't Prime.
  if (m.requires != null && conditionsOff.contains(m.requires)) return false;
  if (m.topCategories != null && !topCategories.contains(p.merchant.category)) {
    return false;
  }
  if (!_channelMatches(m.channels, p.channel)) return false;
  if (m.international != null && m.international != p.isInternational) {
    return false;
  }
  if (m.daysOfWeek.isNotEmpty && !m.daysOfWeek.contains(p.at.weekday)) {
    return false;
  }
  if (m.isDefault) return true;
  if (m.merchants.isEmpty && m.categories.isEmpty && m.mccs.isEmpty) {
    return m.channels.isNotEmpty ||
        m.international != null ||
        m.topCategories != null;
  }
  final hits = [
    if (m.merchants.isNotEmpty)
      merchantId != null && m.merchants.contains(merchantId),
    if (m.categories.isNotEmpty) m.categories.contains(p.merchant.category),
    if (m.mccs.isNotEmpty)
      p.merchant.mcc != null && m.mccs.contains(p.merchant.mcc),
  ];
  return m.requireAll ? hits.every((h) => h) : hits.any((h) => h);
}

String? merchantIdOf(Catalogue c, Merchant m) =>
    findMerchant(c, vpa: m.upiId, name: m.name)?.id;

/// Rewards for one purchase on a card, given cap units already used.
///
/// rewards = earn rate × part under the cap + base rate × part over the cap.
/// Zero if the MCC is excluded or the amount is under the minimum.
Earned earn(
  CatalogueCard c,
  Purchase p, {
  required String? merchantId,
  required int capUsedUnits,
  Set<SpendCategory> topCategories = const {},
  Set<String> conditionsOff = const {},
}) {
  final mcc = p.merchant.mcc;
  final rule = matchingRule(
    c,
    p,
    merchantId,
    topCategories: topCategories,
    conditionsOff: conditionsOff,
  );
  if (mcc != null &&
      c.rewardExcludedMccs.contains(mcc) &&
      !(rule?.ignoresExclusions ?? false)) {
    return const Earned(zeroReason: ZeroReason.mccExcluded);
  }
  if (c.minTxnPaise != null && p.amountPaise < c.minTxnPaise!) {
    return const Earned(zeroReason: ZeroReason.underMinimum);
  }
  if (rule == null) return const Earned();
  final pv = pointValue(c);
  var units = _rounded(c, rule, ruleUnits(rule, p.amountPaise));
  if (rule.maxRewardPaise != null && !rule.isPoints) {
    units = min(units, rule.maxRewardPaise!);
  }
  final cap = c.cap(rule.capId);
  final base = (cap?.noRewardsOverCap ?? false)
      ? null
      : c.earn
            .where((r) => r.match.isDefault && r != rule && r.capId == null)
            .firstOrNull;
  int baseValueOn(int amount) => base == null
      ? 0
      : unitValue(base, _rounded(c, base, ruleUnits(base, amount)), pv);

  // A cap on spend: the rule's rate up to the remaining spend, base rate above.
  // For these caps, cap "units" are paise of spend.
  if (cap?.limitSpendPaise != null) {
    final used = cap!.period == CapPeriod.perTransaction ? 0 : capUsedUnits;
    final under = min(p.amountPaise, max(0, cap.limitSpendPaise! - used));
    final underUnits = _rounded(c, rule, ruleUnits(rule, under));
    final over = p.amountPaise - under;
    return Earned(
      rule: rule,
      units: underUnits,
      value: unitValue(rule, underUnits, pv),
      cappedUnits: under,
      baseRule: over > 0 ? base : null,
      baseValue: over > 0 ? baseValueOn(over) : 0,
      zeroReason: over > 0 ? ZeroReason.capUsed : null,
      capPeriod: cap.period,
    );
  }

  final limit = cap?.limitPoints ?? cap?.limitPaise;
  if (cap == null || limit == null) {
    return Earned(rule: rule, units: units, value: unitValue(rule, units, pv));
  }
  final used = cap.period == CapPeriod.perTransaction ? 0 : capUsedUnits;
  final room = max(0, limit - used);
  if (units <= room) {
    return Earned(
      rule: rule,
      units: units,
      value: unitValue(rule, units, pv),
      cappedUnits: units,
      capPeriod: cap.period,
    );
  }
  // Part of the amount fits under the cap; the rest earns the base rate.
  final amountUnder = units == 0 ? 0 : p.amountPaise * room ~/ units;
  return Earned(
    rule: rule,
    units: room,
    value: unitValue(rule, room, pv),
    cappedUnits: room,
    baseRule: base,
    baseValue: baseValueOn(p.amountPaise - amountUnder),
    zeroReason: ZeroReason.capUsed,
    capPeriod: cap.period,
  );
}

/// Cap units used on [card] in the cap period holding [now], by payments
/// strictly before [now].
int capUsed(
  RewardCap cap,
  UserCard card,
  CatalogueCard rules,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  if (cap.period == CapPeriod.perTransaction) return 0;
  final range = capRange(cap.period, now, card);
  var used = 0;
  for (final pay in s.forMethod(card.id)) {
    if (!range.contains(pay.at) || !pay.at.isBefore(now)) continue;
    final isSpend = pay.direction == TxnDirection.spend;
    final e = earn(
      rules,
      pay.purchase,
      merchantId: merchantIdOf(c, pay.purchase.merchant),
      capUsedUnits: isSpend ? used : 0,
      conditionsOff: card.conditionsOff,
    );
    if (e.rule?.capId == cap.id) {
      used = isSpend ? used + e.cappedUnits : max(0, used - e.cappedUnits);
    }
  }
  return used;
}

/// Spend on [card] in [range] before [now], leaving out [excludedMccs].
/// The user's top spend categories on [card] this period, counting [p], when
/// one of the card's rules depends on them (and its qualifying minimums are
/// met). Empty otherwise.
///
/// The bank ranks at period end, so this ranks a projection: spend so far
/// this period plus last period's spend scaled to the days left. Early in the
/// month it follows the user's usual pattern; at month end it is the actuals.
/// Categories are Clutch's, not the bank's (OneCard doesn't publish its MCC →
/// category list).
Set<SpendCategory> topCategoriesFor(
  CatalogueCard rules,
  UserCard card,
  Purchase p,
  TrackerState s,
  DateTime now,
) {
  final tc = rules.earn
      .map((r) => r.match.topCategories)
      .whereType<TopCategories>()
      .firstOrNull;
  if (tc == null) return const {};
  final range = tc.period == SurchargePeriod.calendarMonth
      ? calendarMonth(now)
      : statementCycle(now, card.billingDay);
  final last = tc.period == SurchargePeriod.calendarMonth
      ? calendarMonth(range.start.subtract(const Duration(days: 1)))
      : statementCycle(
          range.start.subtract(const Duration(days: 1)),
          card.billingDay,
        );
  final daysLeft = daysBetween(now, range.end).clamp(0, range.days);
  final byCat = <SpendCategory, int>{p.merchant.category: p.amountPaise};
  for (final pay in s.forMethod(card.id)) {
    if (!pay.at.isBefore(now)) continue;
    final cat = pay.purchase.merchant.category;
    final amount = pay.signedAmountPaise;
    if (range.contains(pay.at)) {
      byCat[cat] = (byCat[cat] ?? 0) + amount;
    } else if (last.contains(pay.at)) {
      byCat[cat] = (byCat[cat] ?? 0) + amount * daysLeft ~/ last.days;
    }
  }
  byCat.removeWhere((_, v) => v <= 0);
  final qualifying = byCat.values
      .where((v) => v >= (tc.minPerCategoryPaise ?? 0))
      .length;
  if (qualifying < (tc.minCategories ?? 0)) return const {};
  final ranked = byCat.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return ranked.take(tc.count).map((e) => e.key).toSet();
}

int spendIn(
  TrackerState s,
  String cardId,
  DateRange range,
  DateTime now, {
  List<String> excludedMccs = const [],
}) => max(0, _netSpend(s, cardId, range, now, excludedMccs));

int _netSpend(
  TrackerState s,
  String cardId,
  DateRange range,
  DateTime now,
  List<String> excludedMccs,
) {
  var sum = 0;
  for (final pay in s.forMethod(cardId)) {
    if (!range.contains(pay.at) || !pay.at.isBefore(now)) continue;
    if (excludedMccs.contains(pay.purchase.merchant.mcc)) continue;
    sum += pay.signedAmountPaise;
  }
  return sum;
}

/// The user's own figure for [card]'s current [period], if they gave one by [now].
SpentSoFar? spentSoFarFor(
  TrackerState s,
  UserCard card,
  MilestonePeriod period,
  DateTime now,
) {
  final start = milestoneRange(period, now, card).start;
  return s.spentSoFar
      .where(
        (e) =>
            e.cardId == card.id &&
            e.period == period &&
            e.periodStart == start &&
            !e.asOf.isAfter(now),
      )
      .firstOrNull;
}

/// Spend that counts towards a milestone or fee waiver in the current [period]:
/// the user's own figure plus payments since, or every tracked payment.
int targetSpend(
  TrackerState s,
  UserCard card,
  MilestonePeriod period,
  DateTime now, {
  List<String> excludedMccs = const [],
}) {
  final range = milestoneRange(period, now, card);
  final given = spentSoFarFor(s, card, period, now);
  if (given == null) {
    return spendIn(s, card.id, range, now, excludedMccs: excludedMccs);
  }
  final since = DateRange(given.asOf, range.end);
  return max(
    0,
    given.amountPaise + _netSpend(s, card.id, since, now, excludedMccs),
  );
}

/// Payments of at least [minPaise] on [cardId] in [range] before [now]:
/// progress on a payment-count milestone.
int paymentsIn(
  TrackerState s,
  String cardId,
  DateRange range,
  DateTime now, {
  required int minPaise,
  List<String> excludedMccs = const [],
}) {
  var n = 0;
  for (final pay in s.forMethod(cardId)) {
    if (!range.contains(pay.at) || !pay.at.isBefore(now)) continue;
    if (excludedMccs.contains(pay.purchase.merchant.mcc)) continue;
    if (pay.purchase.amountPaise >= minPaise) {
      n += pay.direction == TxnDirection.spend ? 1 : -1;
    }
  }
  return max(0, n);
}

/// Chance of reaching a spend target in [range], in halves (2 = sure, 1 = maybe, 0 = no).
///
/// 1 if the current pace gets there, 0 if it can't be reached in time,
/// 0.5 if more spend is needed than usual.
int chanceHalves(int spent, int target, DateRange range, DateTime now) {
  final daysLeft = daysBetween(now, range.end);
  if (daysLeft <= 0) return 0;
  final daysGone = max(1, daysBetween(range.start, now) + 1);
  if (spent == 0) return 1; // no history in this period yet
  if (spent * range.days ~/ daysGone >= target) return 2;
  final needed = target - spent;
  // ponytail: "can't be reached" = needs over 3× the current daily pace.
  // A guess; tune it against pilot data.
  if (needed * daysGone > 3 * spent * daysLeft) return 0;
  return 1;
}

/// value if this payment crosses [target], else value × amount/target × chance.
({int value, bool completes}) progressValue({
  required int valuePaise,
  required int target,
  required int spent,
  required int amount,
  required DateRange range,
  required DateTime now,
}) {
  if (target <= 0 || valuePaise <= 0 || spent >= target) {
    return (value: 0, completes: false);
  }
  if (spent + amount >= target) return (value: valuePaise, completes: true);
  final halves = chanceHalves(spent, target, range, now);
  return (
    value: valuePaise * amount * halves ~/ (target * 2),
    completes: false,
  );
}

/// The best usable offer for [m] on this purchase, and whether the merchant
/// has any offer at all today.
({Offer? offer, int value}) bestOffer(
  Method m,
  Purchase p,
  String? merchantId,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  if (merchantId == null) return (offer: null, value: 0);
  Offer? best;
  var bestValue = 0;
  for (final o in c.offers) {
    if (!offerApplies(o, m, p, merchantId, s, now)) continue;
    final v = offerValue(o, p.amountPaise);
    if (v > bestValue) {
      best = o;
      bestValue = v;
    }
  }
  return (offer: best, value: bestValue);
}

int offerValue(Offer o, int amount) {
  final raw = switch (o.benefitType) {
    OfferBenefitType.instantPct ||
    OfferBenefitType.cashbackPct => amount * (o.rateBp ?? 0) ~/ 10000,
    OfferBenefitType.instantFlat ||
    OfferBenefitType.cashbackFlat => o.flatPaise ?? 0,
  };
  return min(raw, min(o.maxPaise ?? raw, amount));
}

/// "HDFC Bank", "hdfc", "HDFC Bank Ltd." → "hdfc"; "SBI Card" → "sbi".
String bankKey(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .split(RegExp(r'\s+'))
    .where(
      (w) =>
          w.isNotEmpty &&
          !const {'bank', 'card', 'cards', 'ltd', 'limited'}.contains(w),
    )
    .join(' ');

bool _inStore(PayChannel ch) =>
    ch == PayChannel.upiQr || ch == PayChannel.cardTap;

bool offerApplies(
  Offer o,
  Method m,
  Purchase p,
  String merchantId,
  TrackerState s,
  DateTime now,
) {
  if (o.merchant != merchantId || o.emiOnly) return false;
  final channel = _inStore(p.channel)
      ? OfferChannel.inStore
      : OfferChannel.online;
  if (!o.channels.contains(channel)) return false;
  if (bankKey(o.bank) != bankKey(m.bank)) return false;
  final onUpi = p.channel == PayChannel.upiQr;
  final instrumentOk = switch (o.instrument) {
    OfferInstrument.credit =>
      m.kind == MethodKind.creditCard &&
          !onUpi &&
          (o.cardIds.isEmpty || o.cardIds.contains(m.card!.catalogueCardId)) &&
          !o.excludedCardIds.contains(m.card!.catalogueCardId) &&
          (o.networks.isEmpty || o.networks.contains(m.card!.network)),
    OfferInstrument.debit => m.kind == MethodKind.debitCard && !onUpi,
    OfferInstrument.netBanking => m.kind == MethodKind.netBanking,
    OfferInstrument.upi => m.kind == MethodKind.upiFromAccount,
    OfferInstrument.any => true,
  };
  if (!instrumentOk) return false;
  final day = dateOnly(now);
  if (day.isBefore(o.validFrom) || day.isAfter(o.validTo)) return false;
  if (o.daysOfWeek.isNotEmpty && !o.daysOfWeek.contains(now.weekday)) {
    return false;
  }
  if (o.minTxnPaise != null && p.amountPaise < o.minTxnPaise!) return false;
  if (o.limitCount != null && o.limitPeriod != null) {
    final range = switch (o.limitPeriod!) {
      OfferLimitPeriod.day => DateRange(day, day.add(const Duration(days: 1))),
      OfferLimitPeriod.week => DateRange(
        DateTime(day.year, day.month, day.day - (day.weekday - 1)),
        DateTime(day.year, day.month, day.day - (day.weekday - 1) + 7),
      ),
      OfferLimitPeriod.month => calendarMonth(day),
      OfferLimitPeriod.offer => DateRange(
        o.validFrom,
        o.validTo.add(const Duration(days: 1)),
      ),
    };
    final used = s.payments.where(
      (pay) =>
          pay.direction == TxnDirection.spend &&
          pay.offerId == o.id &&
          range.contains(pay.at) &&
          (o.limitPer == OfferLimitPer.user || pay.methodId == m.id),
    );
    if (used.length >= o.limitCount!) return false;
  }
  return true;
}

/// Every term of a method's value for one purchase.
class Terms {
  Terms(this.method);
  final Method method;

  Offer? offer;
  int offerValue = 0;
  Earned earned = const Earned();
  int pointPaise = 0;
  int milestone = 0;
  Milestone? milestoneHit;
  bool completesMilestone = false;
  int feeWaiver = 0;
  int fees = 0;
  final List<WorkingLine> feeLines = [];
  int fuelWaiver = 0;

  /// Why this method can't be used here; null when usable.
  String? blocker;

  int get rewards => earned.total;

  /// value = offer + rewards + milestone + fee waiver − fees (fuel waiver offsets fees).
  int get value =>
      offerValue + rewards + milestone + feeWaiver - fees + fuelWaiver;
}

/// Scores [m] for [p]. Does not check whether [m] can be used (see recommend).
Terms score(
  Method m,
  Purchase p,
  Wallet w,
  TrackerState s,
  Catalogue c,
  DateTime now,
) {
  final t = Terms(m);
  final merchantId = merchantIdOf(c, p.merchant);
  final o = bestOffer(m, p, merchantId, s, c, now);
  t.offer = o.offer;
  t.offerValue = o.value;

  final card = m.card;
  final rules = m.rules;
  if (card == null || rules == null) return t;

  final top = topCategoriesFor(rules, card, p, s, now);
  final rule = matchingRule(
    rules,
    p,
    merchantId,
    topCategories: top,
    conditionsOff: card.conditionsOff,
  );
  final cap = rules.cap(rule?.capId);
  t.earned = earn(
    rules,
    p,
    merchantId: merchantId,
    capUsedUnits: cap == null ? 0 : capUsed(cap, card, rules, s, c, now),
    topCategories: top,
    conditionsOff: card.conditionsOff,
  );
  t.pointPaise = pointValue(rules);

  // Some cards pay nothing until the cycle's spend reaches a threshold.
  final minCycle = rules.minCycleSpendPaise;
  if (minCycle != null &&
      spendIn(s, card.id, statementCycle(now, card.billingDay), now) +
              p.amountPaise <
          minCycle) {
    t.earned = const Earned(zeroReason: ZeroReason.cycleMinimum);
  }

  final mcc = p.merchant.mcc;
  final milestoneExcluded =
      mcc != null && rules.milestoneExcludedMccs.contains(mcc);
  if (!milestoneExcluded) {
    for (final ms in rules.milestones) {
      if (ms.valuePaise == null) continue;
      final range = milestoneRange(ms.period, now, card);
      if (ms.isCount) {
        // Only a payment big enough to count moves it, by one.
        if (p.amountPaise < (ms.minPaymentPaise ?? 0)) continue;
        final c = progressValue(
          valuePaise: ms.valuePaise!,
          target: ms.paymentsNeeded!,
          spent: paymentsIn(
            s,
            card.id,
            range,
            now,
            minPaise: ms.minPaymentPaise ?? 0,
            excludedMccs: rules.milestoneExcludedMccs,
          ),
          amount: 1,
          range: range,
          now: now,
        );
        if (c.value > 0) {
          t.milestone += c.value;
          t.milestoneHit ??= ms;
          t.completesMilestone |= c.completes;
        }
        continue;
      }
      final r = progressValue(
        valuePaise: ms.valuePaise!,
        target: ms.spendPaise,
        spent: targetSpend(
          s,
          card,
          ms.period,
          now,
          excludedMccs: rules.milestoneExcludedMccs,
        ),
        amount: p.amountPaise,
        range: range,
        now: now,
      );
      if (r.value > 0) {
        t.milestone += r.value;
        t.milestoneHit ??= ms;
        t.completesMilestone |= r.completes;
      }
    }
    final fee = rules.fee.annualPaise ?? 0;
    final waiver = rules.fee.waiverSpendPaise ?? 0;
    if (fee > 0 && waiver > 0) {
      final range = feeYear(now, card.anniversaryMonth);
      t.feeWaiver = progressValue(
        valuePaise: fee,
        target: waiver,
        spent: targetSpend(
          s,
          card,
          MilestonePeriod.feeYear,
          now,
          excludedMccs: rules.milestoneExcludedMccs,
        ),
        amount: p.amountPaise,
        range: range,
        now: now,
      ).value;
    }
  }

  for (final sc in rules.surcharges) {
    if (mcc == null || !sc.mccs.contains(mcc)) continue;
    final prior = sc.periodThresholdPaise == null
        ? 0
        : _spendOnCodes(
            s,
            card.id,
            sc.mccs,
            sc.thresholdPeriod == SurchargePeriod.calendarMonth
                ? calendarMonth(now)
                : statementCycle(now, card.billingDay),
            now,
          );
    final f = surchargeFee(sc, p.amountPaise, priorInPeriodPaise: prior);
    if (f == 0) continue;
    t.fees += f;
    t.feeLines.add(WorkingLine(label: sc.label, amountPaise: -f));
  }
  if (p.isInternational && (rules.forexMarkupBp ?? 0) > 0) {
    final f = p.amountPaise * rules.forexMarkupBp! ~/ 10000;
    t.fees += f;
    t.feeLines.add(
      WorkingLine(
        label: 'Forex markup ${pctLabel(rules.forexMarkupBp!)}',
        amountPaise: -f,
      ),
    );
  }
  final fw = rules.fuelWaiver;
  final isFuel =
      fuelMccs.contains(mcc) ||
      (mcc == null && p.merchant.category == SpendCategory.fuel);
  if (fw != null &&
      isFuel &&
      (fw.merchants.isEmpty || fw.merchants.contains(merchantId)) &&
      p.amountPaise >= (fw.minTxnPaise ?? 0) &&
      p.amountPaise <= (fw.maxTxnPaise ?? p.amountPaise)) {
    var waiver = p.amountPaise * fw.rateBp ~/ 10000;
    if (fw.maxPerCyclePaise != null) {
      final cycle = statementCycle(now, card.billingDay);
      var usedThisCycle = 0;
      for (final pay in s.forMethod(card.id)) {
        final pp = pay.purchase;
        if (pay.direction != TxnDirection.spend) continue;
        if (!cycle.contains(pay.at) || !pay.at.isBefore(now)) continue;
        if (!fuelMccs.contains(pp.merchant.mcc)) continue;
        if (fw.merchants.isNotEmpty &&
            !fw.merchants.contains(merchantIdOf(c, pp.merchant))) {
          continue;
        }
        if (pp.amountPaise < (fw.minTxnPaise ?? 0) ||
            pp.amountPaise > (fw.maxTxnPaise ?? pp.amountPaise)) {
          continue;
        }
        usedThisCycle += pp.amountPaise * fw.rateBp ~/ 10000;
      }
      waiver = min(waiver, max(0, fw.maxPerCyclePaise! - usedThisCycle));
    }
    t.fuelWaiver = waiver;
  }
  return t;
}

/// The fee one payment adds under [sc], given earlier spend on its codes in
/// the threshold period.
///
/// Period threshold, basis "all": the payment that crosses the threshold
/// carries the fee on the whole period's spend; later ones on their own amount.
/// Basis "excess": only the part above the threshold.
int surchargeFee(Surcharge sc, int amount, {int priorInPeriodPaise = 0}) {
  var base = amount;
  final threshold = sc.periodThresholdPaise;
  if (threshold != null) {
    final total = priorInPeriodPaise + amount;
    if (total <= threshold) return 0;
    base = sc.basis == SurchargeBasis.excess
        ? total - max(priorInPeriodPaise, threshold)
        : priorInPeriodPaise <= threshold
        ? total
        : amount;
  } else if (sc.minTxnPaise != null &&
      (sc.strictlyAbove
          ? amount <= sc.minTxnPaise!
          : amount < sc.minTxnPaise!)) {
    return 0;
  }
  final fee = max(sc.flatPaise ?? base * sc.rateBp ~/ 10000, sc.minPaise ?? 0);
  return sc.maxPaise == null ? fee : min(fee, sc.maxPaise!);
}

int _spendOnCodes(
  TrackerState s,
  String cardId,
  List<String> mccs,
  DateRange range,
  DateTime now,
) {
  var sum = 0;
  for (final pay in s.forMethod(cardId)) {
    if (!range.contains(pay.at) || !pay.at.isBefore(now)) continue;
    if (mccs.contains(pay.purchase.merchant.mcc)) {
      sum += pay.signedAmountPaise;
    }
  }
  return max(0, sum);
}

/// 350 bp → '3.5%', 500 → '5%'.
String pctLabel(int bp) {
  final s = (bp / 100).toStringAsFixed(2);
  return '${s.replaceFirst(RegExp(r'\.?0+$'), '')}%';
}
