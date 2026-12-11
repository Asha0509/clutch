// Catalogue models: the parsed form of catalogue.json.
//
// The JSON uses the bank's own units (rupees, percent, "N points per ₹X") so
// every number can be found in the source text. Parsing converts money to int
// paise and percentages to int basis points (1% = 100 bp). Unknown facts are
// null, never guessed. Schema: packages/clutch_engine/schema/catalogue.schema.json

import 'feed.dart';
import 'models.dart';

/// Where a fact came from.
class SourceRef {
  const SourceRef({required this.url, required this.verifiedAt});

  final Uri url;
  final DateTime verifiedAt;

  factory SourceRef.fromJson(Map<String, dynamic> j) => SourceRef(
    url: Uri.parse(j['url'] as String),
    verifiedAt: DateTime.parse(j['verified_at'] as String),
  );
}

enum CapPeriod { statementCycle, calendarMonth, quarter, year, perTransaction }

enum MilestonePeriod { statementCycle, calendarMonth, quarter, year, feeYear }

enum SurchargePeriod { statementCycle, calendarMonth }

enum SurchargeBasis { all, excess }

enum OfferInstrument { credit, debit, netBanking, upi, any }

enum OfferBenefitType { instantPct, instantFlat, cashbackPct, cashbackFlat }

enum OfferLimitPer { card, user }

enum OfferLimitPeriod { day, week, month, offer }

enum OfferChannel { inStore, online }

/// What an earn rule applies to. Empty lists mean "any". [isDefault] matches everything.
class EarnMatch {
  const EarnMatch({
    this.merchants = const [],
    this.categories = const [],
    this.mccs = const [],
    this.channels = const [],
    this.isDefault = false,
    this.international,
    this.daysOfWeek = const [],
    this.requireAll = false,
    this.topCategories,
    this.requires,
  });

  /// Merchant ids from [Catalogue.merchants].
  final List<String> merchants;
  final List<SpendCategory> categories;
  final List<String> mccs;
  final List<PayChannel> channels;
  final bool isDefault;

  /// true: only payments abroad / in foreign currency; false: only domestic;
  /// null: either.
  final bool? international;

  /// ISO weekdays (1 = Monday) the rule applies on, e.g. weekend dining. Empty = every day.
  final List<int> daysOfWeek;

  /// Every non-empty list (merchants, categories, mccs) must match, e.g. Uber
  /// only on MCC 4121. Default: any one of them.
  final bool requireAll;

  /// Only the user's own top spend categories on this card (OneCard 5X).
  final TopCategories? topCategories;

  /// A [CardCondition] id the holder must meet, e.g. `amazon_prime`. Skipped
  /// when the user switched that condition off ([UserCard.conditionsOff]).
  final String? requires;

  factory EarnMatch.fromJson(Map<String, dynamic> j) => EarnMatch(
    merchants: _strings(j['merchants']),
    categories: _strings(
      j['categories'],
    ).map(SpendCategory.values.byName).toList(),
    mccs: _strings(j['mccs']),
    channels: _strings(j['channels']).map(_payChannel).toList(),
    isDefault: j['default'] as bool? ?? false,
    international: j['international'] as bool?,
    daysOfWeek: ((j['days_of_week'] as List?) ?? const [])
        .map((d) => (d as num).toInt())
        .toList(),
    requireAll: j['require_all'] as bool? ?? false,
    topCategories: j['top_categories'] == null
        ? null
        : TopCategories.fromJson(j['top_categories'] as Map<String, dynamic>),
    requires: j['requires'] as String?,
  );
}

/// "5X on your top 2 categories each month, if you spend ₹750+ in 3+
/// categories": ranked by the user's spend on that card in [period].
class TopCategories {
  const TopCategories({
    required this.count,
    this.period = SurchargePeriod.calendarMonth,
    this.minCategories,
    this.minPerCategoryPaise,
  });

  final int count;
  final SurchargePeriod period;
  final int? minCategories;
  final int? minPerCategoryPaise;

  factory TopCategories.fromJson(Map<String, dynamic> j) => TopCategories(
    count: (j['count'] as num).toInt(),
    period: j['period'] == 'statement_cycle'
        ? SurchargePeriod.statementCycle
        : SurchargePeriod.calendarMonth,
    minCategories: (j['min_categories'] as num?)?.toInt(),
    minPerCategoryPaise: _paise(j['min_per_category_inr']),
  );
}

/// One earn rule. Rules are checked in order; the first match wins.
///
/// Cashback: [rateBp] of the amount. Points: [points] per [perPaise] spent,
/// counted in whole blocks.
class EarnRule {
  const EarnRule({
    required this.match,
    required this.label,
    this.rateBp,
    this.points,
    this.perPaise,
    this.capId,
    this.source,
    this.minTxnPaise,
    this.ignoresExclusions = false,
    this.maxTxnPaise,
    this.maxRewardPaise,
    this.pointValuePaise,
  });

  final EarnMatch match;
  final String label;
  final int? rateBp;

  /// Points per spend block; can be fractional (e.g. 0.7 per ₹100).
  final double? points;
  final int? perPaise;
  final String? capId;
  final SourceRef? source;

  /// This rule only applies from this amount (e.g. 10% on Swiggy from ₹249);
  /// below it, the next matching rule applies.
  final int? minTxnPaise;

  /// The bank says this rule earns even on codes it otherwise excludes
  /// (e.g. 5% on bills paid through Google Pay).
  final bool ignoresExclusions;

  /// This rule applies only up to this amount per payment (e.g. 1X on UPI up
  /// to ₹2,000); above it the next matching rule applies.
  final int? maxTxnPaise;

  /// Most cashback one payment can earn under this rule (e.g. ₹100).
  final int? maxRewardPaise;

  /// ₹ per point for this rule's points when they differ from the card's
  /// (a card earning two currencies, e.g. Kiwis and YES Bank points).
  final int? pointValuePaise;

  bool get isPoints => points != null;

  factory EarnRule.fromJson(Map<String, dynamic> j) => EarnRule(
    match: EarnMatch.fromJson(j['match'] as Map<String, dynamic>),
    label: j['label'] as String,
    rateBp: _bp(j['rate_pct']),
    points: (j['points'] as num?)?.toDouble(),
    perPaise: _paise(j['per_inr']),
    capId: j['cap_id'] as String?,
    source: _source(j['source']),
    minTxnPaise: _paise(j['min_txn_inr']),
    ignoresExclusions: j['ignores_exclusions'] as bool? ?? false,
    maxTxnPaise: _paise(j['max_txn_inr']),
    maxRewardPaise: _paise(j['max_reward_inr']),
    pointValuePaise: _paise(j['point_value_inr']),
  );
}

/// A limit on rewards earned, in rupees (cashback) or points.
class RewardCap {
  const RewardCap({
    required this.id,
    required this.period,
    this.limitPaise,
    this.limitPoints,
    this.source,
    this.limitSpendPaise,
    this.noRewardsOverCap = false,
  });

  final String id;
  final CapPeriod period;
  final int? limitPaise;
  final int? limitPoints;

  /// A cap on eligible *spend* (e.g. points only on the first ₹35,000 of
  /// utility spend a cycle); spend above it earns the base rate.
  final int? limitSpendPaise;

  /// Past the cap the bank pays nothing (ICICI), instead of the base rate.
  final bool noRewardsOverCap;
  final SourceRef? source;

  factory RewardCap.fromJson(Map<String, dynamic> j) => RewardCap(
    id: j['id'] as String,
    period: _enum(CapPeriod.values, j['period']),
    limitPaise: _paise(j['limit_inr']),
    limitPoints: (j['limit_points'] as num?)?.toInt(),
    source: _source(j['source']),
    limitSpendPaise: _paise(j['limit_spend_inr']),
    noRewardsOverCap: j['over_cap'] == 'none',
  );
}

class Milestone {
  const Milestone({
    required this.id,
    required this.spendPaise,
    required this.period,
    required this.label,
    this.valuePaise,
    this.source,
    this.paymentsNeeded,
    this.minPaymentPaise,
  });

  final String id;

  /// Spend target. 0 for a payment-count milestone ([paymentsNeeded]).
  final int spendPaise;
  final MilestonePeriod period;
  final String label;

  /// Null when the reward's rupee value isn't stated by the bank.
  final int? valuePaise;
  final SourceRef? source;

  /// "4 payments of ₹1,500+ in a month" (Amex MRCC): the count, and the
  /// smallest payment that counts. Null for a spend milestone.
  final int? paymentsNeeded;
  final int? minPaymentPaise;

  bool get isCount => paymentsNeeded != null;

  factory Milestone.fromJson(Map<String, dynamic> j) {
    final pay = j['payments'] as Map<String, dynamic>?;
    return Milestone(
      id: j['id'] as String,
      spendPaise: _paise(j['spend_inr']) ?? 0,
      period: _enum(MilestonePeriod.values, j['period']),
      label: j['label'] as String,
      valuePaise: _paise(j['value_inr']),
      source: _source(j['source']),
      paymentsNeeded: (pay?['count'] as num?)?.toInt(),
      minPaymentPaise: _paise(pay?['min_txn_inr']),
    );
  }
}

/// A benefit a card holds (lounge visits, insurance cover…), from the catalogue.
class CardBenefit {
  const CardBenefit({
    required this.id,
    required this.kind,
    required this.title,
    this.detail,
    this.count,
    this.period,
    this.valuePaise,
    this.unlockSpendPaise,
    this.source,
  });

  final String id;

  /// lounge | insurance | movies | dining | golf | other.
  final String kind;
  final String title;
  final String? detail;

  /// Uses per [period]. Null = not counted (e.g. insurance cover).
  final int? count;
  final MilestonePeriod? period;
  final int? valuePaise;

  /// Spend in the previous period that unlocks it.
  final int? unlockSpendPaise;
  final SourceRef? source;

  factory CardBenefit.fromJson(Map<String, dynamic> j) => CardBenefit(
    id: j['id'] as String,
    kind: j['kind'] as String,
    title: j['title'] as String,
    detail: j['detail'] as String?,
    count: j['count'] as int?,
    period: j['period'] == null
        ? null
        : _enum(MilestonePeriod.values, j['period']),
    valuePaise: _paise(j['value_inr']),
    unlockSpendPaise: _paise(j['unlock_spend_inr']),
    source: _source(j['source']),
  );
}

/// Fees exclude GST, as banks quote them.
class FeeRule {
  const FeeRule({
    this.annualPaise,
    this.joiningPaise,
    this.waiverSpendPaise,
    this.source,
  });

  final int? annualPaise;
  final int? joiningPaise;
  final int? waiverSpendPaise;
  final SourceRef? source;

  factory FeeRule.fromJson(Map<String, dynamic> j) => FeeRule(
    annualPaise: _paise(j['annual_inr']),
    joiningPaise: _paise(j['joining_inr']),
    waiverSpendPaise: _paise(j['waiver_spend_inr']),
    source: _source(j['source']),
  );
}

/// A fee the bank adds for some merchant codes, e.g. 1% on rent.
class Surcharge {
  const Surcharge({
    required this.mccs,
    required this.rateBp,
    required this.label,
    this.minTxnPaise,
    this.source,
    this.flatPaise,
    this.maxPaise,
    this.minPaise,
    this.periodThresholdPaise,
    this.thresholdPeriod = SurchargePeriod.statementCycle,
    this.basis = SurchargeBasis.all,
    this.strictlyAbove = false,
  });

  final List<String> mccs;

  /// The bank says "exceeding ₹1,000": a payment of exactly [minTxnPaise]
  /// has no fee. Default: at or above.
  final bool strictlyAbove;

  /// 0 when the fee is flat ([flatPaise]).
  final int rateBp;
  final String label;

  /// Applies only at or above this amount (e.g. utilities over ₹50,000).
  final int? minTxnPaise;
  final SourceRef? source;

  /// A flat fee per payment instead of a percentage (e.g. ₹199 on rent).
  final int? flatPaise;

  /// Most the fee can be (e.g. capped at ₹3,000).
  final int? maxPaise;

  /// Least the fee can be ("2.5% or ₹10, whichever is higher").
  final int? minPaise;

  /// Applies once spend on these codes in [thresholdPeriod] passes this.
  final int? periodThresholdPaise;
  final SurchargePeriod thresholdPeriod;

  /// Once past the threshold, the fee is on all of it or only the excess.
  final SurchargeBasis basis;

  factory Surcharge.fromJson(Map<String, dynamic> j) => Surcharge(
    mccs: _strings(j['mccs']),
    rateBp: _bp(j['pct']) ?? 0,
    label: j['label'] as String,
    minTxnPaise: _paise(j['min_txn_inr']),
    source: _source(j['source']),
    flatPaise: _paise(j['flat_inr']),
    maxPaise: _paise(j['max_inr']),
    minPaise: _paise(j['min_inr']),
    periodThresholdPaise: _paise(j['period_threshold_inr']),
    thresholdPeriod: j['threshold_period'] == null
        ? SurchargePeriod.statementCycle
        : _enum(SurchargePeriod.values, j['threshold_period']),
    basis: j['basis'] == null
        ? SurchargeBasis.all
        : _enum(SurchargeBasis.values, j['basis']),
    strictlyAbove: j['strictly_above'] as bool? ?? false,
  );
}

class FuelWaiver {
  const FuelWaiver({
    required this.rateBp,
    this.minTxnPaise,
    this.maxTxnPaise,
    this.maxPerCyclePaise,
    this.source,
    this.merchants = const [],
  });

  final int rateBp;
  final int? minTxnPaise;
  final int? maxTxnPaise;
  final int? maxPerCyclePaise;
  final SourceRef? source;

  /// Only at these merchant ids (e.g. BPCL pumps). Empty = any fuel station.
  final List<String> merchants;

  factory FuelWaiver.fromJson(Map<String, dynamic> j) => FuelWaiver(
    rateBp: _bp(j['pct'])!,
    minTxnPaise: _paise(j['min_txn_inr']),
    maxTxnPaise: _paise(j['max_txn_inr']),
    maxPerCyclePaise: _paise(j['max_per_cycle_inr']),
    source: _source(j['source']),
    merchants: _strings(j['merchants']),
  );
}

/// Something about the holder a card's rules depend on, e.g. Amazon Prime
/// membership for ICICI Amazon Pay's 5%. The UI shows one switch per
/// condition; all are on unless the user switches one off.
class CardCondition {
  const CardCondition({required this.id, required this.label});

  final String id;

  /// Switch text, e.g. "I'm an Amazon Prime member".
  final String label;

  factory CardCondition.fromJson(Map<String, dynamic> j) =>
      CardCondition(id: j['id'] as String, label: j['label'] as String);
}

class CatalogueCard {
  const CatalogueCard({
    required this.id,
    required this.bank,
    required this.name,
    required this.networks,
    required this.earn,
    required this.source,
    this.fee = const FeeRule(),
    this.caps = const [],
    this.minTxnPaise,
    this.rewardExcludedMccs = const [],
    this.milestoneExcludedMccs = const [],
    this.surcharges = const [],
    this.fuelWaiver,
    this.milestones = const [],
    this.benefits = const [],
    this.pointValuePaise = const {},
    this.forexMarkupBp,
    this.pointsExpiryMonths,
    this.roundsRewardsDownToRupee = false,
    this.minCycleSpendPaise,
    this.isDebit = false,
    this.effectiveFrom,
    this.effectiveTo,
    this.conditions = const [],
  });

  final String id;
  final String bank;

  /// Holder conditions some [earn] rules require (see [EarnMatch.requires]).
  final List<CardCondition> conditions;
  final String name;
  final List<CardNetwork> networks;

  /// `kind: debit`: belongs to a bank account, not offered as a credit card.
  final bool isDebit;

  /// This version's rules apply on days in [effectiveFrom, effectiveTo]
  /// (either end open). A card id can have several versions.
  final DateTime? effectiveFrom;
  final DateTime? effectiveTo;

  bool inForceOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return (effectiveFrom == null || !d.isBefore(effectiveFrom!)) &&
        (effectiveTo == null || !d.isAfter(effectiveTo!));
  }

  final FeeRule fee;
  final List<EarnRule> earn;
  final List<RewardCap> caps;
  final int? minTxnPaise;
  final List<String> rewardExcludedMccs;

  /// Also used for fee-waiver spend.
  final List<String> milestoneExcludedMccs;
  final List<Surcharge> surcharges;
  final FuelWaiver? fuelWaiver;
  final List<Milestone> milestones;
  final List<CardBenefit> benefits;

  /// ₹ value of one point by redemption route, e.g. {'statement_credit': 25}.
  /// Empty for cashback cards.
  final Map<String, int> pointValuePaise;
  final int? forexMarkupBp;

  /// Months points last from the day they are credited, as the bank states
  /// it; 0 = they never expire while the card is active; null = not known.
  final int? pointsExpiryMonths;

  /// The bank credits cashback in whole rupees per transaction, rounded down
  /// (e.g. SBI: ₹2,999 × 5% = ₹149).
  final bool roundsRewardsDownToRupee;

  /// Rewards are paid only once the statement cycle's spend reaches this.
  final int? minCycleSpendPaise;
  final SourceRef source;

  String get label => '$bank $name';

  CatalogueCardSummary get summary => CatalogueCardSummary(
    id: id,
    bank: bank,
    name: name,
    networks: networks,
    annualFeePaise: fee.annualPaise ?? 0,
    conditions: conditions,
    asksRenewalMonth:
        fee.annualPaise != 0 ||
        milestones.any((m) => m.period == MilestonePeriod.feeYear),
  );

  RewardCap? cap(String? id) =>
      id == null ? null : caps.where((c) => c.id == id).firstOrNull;

  factory CatalogueCard.fromJson(Map<String, dynamic> j) => CatalogueCard(
    id: j['id'] as String,
    bank: j['bank'] as String,
    name: j['name'] as String,
    networks: _strings(j['networks']).map(CardNetwork.values.byName).toList(),
    fee: j['fee'] == null
        ? const FeeRule()
        : FeeRule.fromJson(j['fee'] as Map<String, dynamic>),
    earn: _list(j['earn'], EarnRule.fromJson),
    caps: _list(j['caps'], RewardCap.fromJson),
    minTxnPaise: _paise(j['min_txn_inr']),
    rewardExcludedMccs: _strings(j['reward_excluded_mcc']),
    milestoneExcludedMccs: _strings(j['milestone_excluded_mcc']),
    surcharges: _list(j['surcharges'], Surcharge.fromJson),
    fuelWaiver: j['fuel_waiver'] == null
        ? null
        : FuelWaiver.fromJson(j['fuel_waiver'] as Map<String, dynamic>),
    milestones: _list(j['milestones'], Milestone.fromJson),
    benefits: _list(j['benefits'], CardBenefit.fromJson),
    conditions: _list(j['conditions'], CardCondition.fromJson),
    pointValuePaise: {
      for (final e
          in ((j['point_value_inr'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: _paise(e.value)!,
    },
    forexMarkupBp: _bp(j['forex_markup_pct']),
    pointsExpiryMonths: switch (j['points_expiry']) {
      {'never': true} => 0,
      {'months': final int m} => m,
      _ => null,
    },
    roundsRewardsDownToRupee: j['reward_rounding'] == 'rupee_down',
    minCycleSpendPaise: _paise(j['min_cycle_spend_inr']),
    isDebit: j['kind'] == 'debit',
    effectiveFrom: j['effective_from'] == null
        ? null
        : DateTime.parse(j['effective_from'] as String),
    effectiveTo: j['effective_to'] == null
        ? null
        : DateTime.parse(j['effective_to'] as String),
    source: SourceRef.fromJson(j['source'] as Map<String, dynamic>),
  );
}

/// A known store: its names, UPI handles and merchant code.
class MerchantEntry {
  const MerchantEntry({
    required this.id,
    required this.names,
    required this.category,
    this.upiHandles = const [],
    this.mcc,
  });

  final String id;
  final List<String> names;
  final SpendCategory category;

  /// Exact VPAs, or a prefix ending in '@' or '.' matched against the VPA.
  final List<String> upiHandles;
  final String? mcc;

  factory MerchantEntry.fromJson(Map<String, dynamic> j) => MerchantEntry(
    id: j['id'] as String,
    names: _strings(j['names']),
    category: SpendCategory.values.byName(j['category'] as String),
    upiHandles: _strings(j['upi_handles']),
    mcc: j['mcc'] as String?,
  );
}

class Offer {
  const Offer({
    required this.id,
    required this.bank,
    required this.title,
    required this.instrument,
    required this.merchant,
    required this.channels,
    required this.benefitType,
    required this.validFrom,
    required this.validTo,
    required this.source,
    this.cardIds = const [],
    this.excludedCardIds = const [],
    this.networks = const [],
    this.rateBp,
    this.flatPaise,
    this.maxPaise,
    this.minTxnPaise,
    this.emiOnly = false,
    this.limitPer,
    this.limitCount,
    this.limitPeriod,
    this.daysOfWeek = const [],
    this.promoCode,
  });

  final String id;
  final String bank;
  final String title;
  final OfferInstrument instrument;

  /// Empty = every card of [bank] with [instrument].
  final List<String> cardIds;

  /// Cards of [bank] the offer leaves out ("all SBI cards except Cashback").
  final List<String> excludedCardIds;
  final List<CardNetwork> networks;

  /// Merchant id from [Catalogue.merchants].
  final String merchant;
  final List<OfferChannel> channels;
  final OfferBenefitType benefitType;

  /// Comes off the price at checkout, not as cashback later.
  bool get isInstant =>
      benefitType == OfferBenefitType.instantPct ||
      benefitType == OfferBenefitType.instantFlat;
  final int? rateBp;
  final int? flatPaise;
  final int? maxPaise;
  final int? minTxnPaise;
  final bool emiOnly;
  final OfferLimitPer? limitPer;
  final int? limitCount;
  final OfferLimitPeriod? limitPeriod;

  /// Inclusive dates (local).
  final DateTime validFrom;
  final DateTime validTo;

  /// ISO weekdays, 1 = Monday. Empty = every day.
  final List<int> daysOfWeek;
  final String? promoCode;
  final SourceRef source;

  factory Offer.fromJson(Map<String, dynamic> j) {
    final eligible = j['eligible'] as Map<String, dynamic>;
    final benefit = j['benefit'] as Map<String, dynamic>;
    final limit = j['limit'] as Map<String, dynamic>?;
    final valid = j['valid'] as Map<String, dynamic>;
    return Offer(
      id: j['id'] as String,
      bank: j['bank'] as String,
      title: j['title'] as String,
      instrument: _enum(OfferInstrument.values, eligible['instrument']),
      cardIds: _strings(eligible['card_ids']),
      excludedCardIds: _strings(eligible['excluded_card_ids']),
      networks: _strings(
        eligible['networks'],
      ).map(CardNetwork.values.byName).toList(),
      merchant: j['merchant'] as String,
      channels: _strings(
        j['channels'],
      ).map((c) => _enum(OfferChannel.values, c)).toList(),
      benefitType: _enum(OfferBenefitType.values, benefit['type']),
      rateBp: _bp(benefit['value_pct']),
      flatPaise: _paise(benefit['value_inr']),
      maxPaise: _paise(benefit['max_inr']),
      minTxnPaise: _paise(j['min_txn_inr']),
      emiOnly: j['emi_only'] as bool? ?? false,
      limitPer: limit == null
          ? null
          : _enum(OfferLimitPer.values, limit['per']),
      limitCount: (limit?['count'] as num?)?.toInt(),
      limitPeriod: limit == null
          ? null
          : _enum(OfferLimitPeriod.values, limit['period']),
      validFrom: DateTime.parse(valid['from'] as String),
      validTo: DateTime.parse(valid['to'] as String),
      daysOfWeek: ((valid['days_of_week'] as List?) ?? const [])
          .map((d) => (d as num).toInt())
          .toList(),
      promoCode: j['promo_code'] as String?,
      source: SourceRef.fromJson(j['source'] as Map<String, dynamic>),
    );
  }
}

/// An announced rule change, e.g. a reward rate cut from a date.
class CatalogueChange {
  const CatalogueChange({
    required this.id,
    required this.cardId,
    required this.field,
    required this.summary,
    required this.effective,
    required this.source,
    this.from,
    this.to,
  });

  final String id;
  final String cardId;

  /// A path into the card record, e.g. 'earn[0].rate_pct'.
  final String field;
  final Object? from;
  final Object? to;
  final DateTime effective;
  final String summary;
  final SourceRef source;

  factory CatalogueChange.fromJson(Map<String, dynamic> j) => CatalogueChange(
    id: j['id'] as String,
    cardId: j['card_id'] as String,
    field: j['field'] as String,
    from: j['from'],
    to: j['to'],
    effective: DateTime.parse(j['effective'] as String),
    summary: j['summary'] as String,
    source: SourceRef.fromJson(j['source'] as Map<String, dynamic>),
  );
}

/// A bank, RBI or UPI update for the feed. Unlike [CatalogueChange] it needs no
/// rule field or date, so it can say "the INOX benefit ends".
class BankUpdate {
  const BankUpdate({
    required this.id,
    required this.title,
    required this.summary,
    required this.topic,
    required this.published,
    required this.source,
    this.bank,
    this.cardIds = const [],
    this.allCards = false,
    this.effective,
    this.before,
    this.after,
    this.changeId,
  });

  final String id;

  /// Null for RBI and UPI rules.
  final String? bank;
  final String title;
  final String summary;
  final FeedTopic topic;

  /// Catalogue card ids it is about.
  final List<String> cardIds;

  /// With no [cardIds]: every card of [bank].
  final bool allCards;
  final DateTime published;
  final DateTime? effective;
  final String? before;
  final String? after;

  /// The [CatalogueChange.id] that prices it, if one does.
  final String? changeId;
  final SourceRef source;

  factory BankUpdate.fromJson(Map<String, dynamic> j) => BankUpdate(
    id: j['id'] as String,
    bank: j['bank'] as String?,
    title: j['title'] as String,
    summary: j['summary'] as String,
    topic: _enum(FeedTopic.values, j['topic']),
    cardIds: _strings(j['card_ids']),
    allCards: j['all_cards'] as bool? ?? false,
    published: DateTime.parse(j['published'] as String),
    effective: j['effective'] == null
        ? null
        : DateTime.parse(j['effective'] as String),
    before: j['before'] as String?,
    after: j['after'] as String?,
    changeId: j['change_id'] as String?,
    source: SourceRef.fromJson(j['source'] as Map<String, dynamic>),
  );
}

class Catalogue {
  const Catalogue({
    required this.version,
    required this.generatedAt,
    this.mccCategories = const {},
    this.upiCreditBlockedMccs = const [],
    this.merchants = const [],
    this.cards = const [],
    this.offers = const [],
    this.changes = const [],
    this.updates = const [],
    this.smsTemplates = const [],
  });

  final String version;
  final DateTime generatedAt;
  final Map<String, SpendCategory> mccCategories;

  /// Merchant codes where RuPay credit cards can't be used on UPI (NPCI).
  final List<String> upiCreditBlockedMccs;
  final List<MerchantEntry> merchants;
  final List<CatalogueCard> cards;
  final List<Offer> offers;
  final List<CatalogueChange> changes;

  /// Bank, RBI and UPI news for the feed, each approved by a person.
  final List<BankUpdate> updates;

  /// Bank SMS formats, shipped as data so new formats need no app update.
  final List<SmsTemplate> smsTemplates;

  /// The version of card [id] in force on [at] (default: today). Rule changes
  /// are new versions with `effective_from`, so past payments keep the rules
  /// of their day and new ones switch on the effective date.
  CatalogueCard? card(String id, {DateTime? at}) {
    final day = at ?? DateTime.now();
    final versions = cards.where((c) => c.id == id);
    return versions.where((c) => c.inForceOn(day)).firstOrNull ??
        versions.firstOrNull; // ponytail: no version that day → the first
  }

  /// One entry per card id: the version in force on [at] (default: today).
  List<CatalogueCard> currentCards({DateTime? at}) => [
    for (final id in {for (final c in cards) c.id}) card(id, at: at)!,
  ];

  factory Catalogue.fromJson(Map<String, dynamic> j) => Catalogue(
    version: j['version'] as String,
    generatedAt: DateTime.parse(j['generated_at'] as String),
    mccCategories: {
      for (final e
          in ((j['mcc_categories'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: SpendCategory.values.byName(e.value as String),
    },
    upiCreditBlockedMccs: _strings(
      (j['upi_credit_blocked'] as Map<String, dynamic>?)?['mccs'],
    ),
    merchants: _skipBroken(j['merchants'], MerchantEntry.fromJson),
    cards: _skipBroken(j['cards'], CatalogueCard.fromJson),
    offers: _skipBroken(j['offers'], Offer.fromJson),
    changes: _skipBroken(j['changes'], CatalogueChange.fromJson),
    updates: _skipBroken(j['updates'], BankUpdate.fromJson),
    smsTemplates: _skipBroken(j['sms_templates'], SmsTemplate.fromJson),
  );
}

/// One bank SMS format: a regex with named groups (amount, merchant, last4,
/// date, ref, total, min, due, points), tried for messages from [senders].
class SmsTemplate {
  const SmsTemplate({
    required this.id,
    required this.bank,
    required this.senders,
    required this.kind,
    required this.pattern,
  });

  final String id;
  final String bank;

  /// DLT header codes such as 'HDFCBK'.
  final List<String> senders;

  /// card_spend | card_refund | reversal | upi_debit | upi_credit |
  /// account_debit | account_credit | statement | payment_received |
  /// due_reminder | mandate | mandate_debit | points.
  final String kind;
  final String pattern;

  factory SmsTemplate.fromJson(Map<String, dynamic> j) => SmsTemplate(
    id: j['id'] as String,
    bank: j['bank'] as String,
    senders: _strings(j['senders']),
    kind: j['kind'] as String,
    pattern: j['pattern'] as String,
  );
}

// --- parsing helpers ---

List<String> _strings(Object? v) =>
    ((v as List?) ?? const []).cast<String>().toList();

/// Top-level records an older app can't read (a field or value added by a
/// newer catalogue) are skipped one by one, so one record never takes the
/// whole catalogue down. The rest still loads.
List<T> _skipBroken<T>(Object? v, T Function(Map<String, dynamic>) f) => [
  for (final e in (v as List?) ?? const [])
    if (_tryParse(e, f) case final T x) x,
];

T? _tryParse<T>(Object? e, T Function(Map<String, dynamic>) f) {
  try {
    return f(e as Map<String, dynamic>);
  } on Object {
    return null;
  }
}

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    ((v as List?) ?? const [])
        .map((e) => f(e as Map<String, dynamic>))
        .toList();

SourceRef? _source(Object? v) =>
    v == null ? null : SourceRef.fromJson(v as Map<String, dynamic>);

/// Rupees (as written by the bank) → paise.
int? _paise(Object? v) => v == null ? null : ((v as num) * 100).round();

/// Percent → basis points: 3.5 → 350.
int? _bp(Object? v) => v == null ? null : ((v as num) * 100).round();

/// snake_case JSON value → camelCase enum value.
T _enum<T extends Enum>(List<T> values, Object? v) {
  final camel = (v as String).replaceAllMapped(
    RegExp(r'_([a-z])'),
    (m) => m[1]!.toUpperCase(),
  );
  return values.byName(camel);
}

PayChannel _payChannel(String v) => switch (v) {
  'upi' => PayChannel.upiQr,
  'in_store' => PayChannel.cardTap,
  'online' => PayChannel.online,
  'net_banking' => PayChannel.netBanking,
  _ => throw FormatException('Unknown channel: $v'),
};
