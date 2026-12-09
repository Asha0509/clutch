import 'catalogue.dart' show CardCondition, MilestonePeriod;
import 'ledger.dart';

// Plain immutable models. Money = int paise. Dates = DateTime (local).
// Additive changes only: new fields must have defaults.

enum SpendCategory {
  grocery,
  dining,
  fuel,
  electronics,
  fashion,
  travel,
  utilities,
  telecom,
  rent,
  insurance,
  education,
  government,
  entertainment,
  pharmacy,
  jewellery,
  other,
}

/// The app's look. Light by default.
enum AppThemeMode { light, dark, system }

enum PayChannel { upiQr, cardTap, online, netBanking }

enum MethodKind { creditCard, upiFromAccount, debitCard, netBanking }

enum CardNetwork { visa, mastercard, rupay, amex, diners }

enum AlertKind {
  dueDate,
  renewalFee,
  milestoneClose,
  pointsExpiring,
  bankChange,
  capNearlyUsed,
}

enum Period { month, quarter, year }

/// A card the user holds. No card number, CVV or PIN, ever.
class UserCard {
  const UserCard({
    required this.id,
    required this.catalogueCardId,
    required this.bank,
    required this.name,
    required this.last4,
    required this.network,
    required this.billingDay,
    required this.dueDay,
    required this.anniversaryMonth,
    this.isDefault = false,
    this.paysInFull = true,
    this.pointsBalance,
    this.upiLinked = false,
    this.conditionsOff = const {},
  });

  /// [CardCondition] ids the holder does NOT meet (switched off). Empty = all
  /// met, which is the default.
  final Set<String> conditionsOff;

  final String id;
  final String catalogueCardId;
  final String bank;
  final String name;
  final String last4;
  final CardNetwork network;
  final int billingDay;
  final int dueDay;
  final int anniversaryMonth;
  final bool isDefault;
  final bool paysInFull;
  final int? pointsBalance;

  /// Linked to a UPI app. Only RuPay credit cards can be, and only these pay merchants on UPI.
  final bool upiLinked;

  String get label => '$bank $name';
}

/// A bank account the user pays from: UPI from the account, its debit card,
/// or net banking. No account number, ever.
class BankAccount {
  const BankAccount({
    required this.id,
    required this.bank,
    required this.label,
    this.hasDebitCard = true,
    this.upiEnabled = true,
    this.isDefault = false,
    this.accountLast4,
    this.debitLast4,
    this.debitNetwork,
    this.debitCatalogueId,
  });

  final String id;
  final String bank;

  /// e.g. "HDFC Savings".
  final String label;
  final bool hasDebitCard;
  final bool upiEnabled;
  final bool isDefault;

  /// Last 4 digits only, to match bank SMS ("A/c XX1234"). Never the full number.
  final String? accountLast4;
  final String? debitLast4;
  final CardNetwork? debitNetwork;

  /// The debit card's catalogue entry (`kind: debit`), from
  /// [ClutchRepository.debitCardsFor]. Null: scored as a plain debit card.
  final String? debitCatalogueId;
}

/// A card as listed in the catalogue, for the Add card search.
class CatalogueCardSummary {
  const CatalogueCardSummary({
    required this.id,
    required this.bank,
    required this.name,
    required this.networks,
    this.annualFeePaise = 0,
    this.conditions = const [],
    this.asksRenewalMonth = true,
  });

  final String id;
  final String bank;
  final String name;
  final List<CardNetwork> networks;
  final int annualFeePaise;

  /// One switch each when adding the card, on by default ("I'm an Amazon
  /// Prime member"). Empty for most cards.
  final List<CardCondition> conditions;

  /// False for a lifetime-free card with no yearly milestone of its own:
  /// it has no renewal, so don't ask for the renewal month (keep the default).
  final bool asksRenewalMonth;
}

class Merchant {
  const Merchant({
    required this.name,
    required this.category,
    this.upiId,
    this.mcc,
    this.confidence = 1.0,
    this.isPerson = false,
    this.qrAmountPaise,
  });

  final String name;
  final SpendCategory category;
  final String? upiId;
  final String? mcc;

  /// 0–1. Below 0.7 the UI asks the user to confirm the category.
  final double confidence;

  /// A personal UPI ID: credit cards cannot pay people on UPI.
  final bool isPerson;

  /// Amount fixed by the QR (its `am` field), to pre-fill Pay. Null if none.
  final int? qrAmountPaise;
}

class Purchase {
  const Purchase({
    required this.amountPaise,
    required this.merchant,
    required this.channel,
    required this.at,
    this.isInternational = false,
  });

  final int amountPaise;
  final Merchant merchant;
  final PayChannel channel;
  final DateTime at;

  /// Charged in a foreign currency or by a merchant abroad: forex markup applies.
  final bool isInternational;
}

/// One line of "How we worked this out".
class WorkingLine {
  const WorkingLine({
    required this.label,
    required this.amountPaise,
    this.note,
  });

  final String label;
  final int amountPaise;
  final String? note;
}

/// One way to pay, scored for a purchase.
class PayOption {
  const PayOption({
    required this.methodId,
    required this.kind,
    required this.label,
    required this.valuePaise,
    required this.savedVsDefaultPaise,
    required this.reasonLines,
    this.bank,
    this.last4,
    this.whyNot,
    this.working = const [],
    this.offerLabel,
    this.extraDaysToPay,
    this.completesMilestone = false,
  });

  final String methodId;
  final MethodKind kind;
  final String label;
  final String? bank;
  final String? last4;
  final int valuePaise;
  final int savedVsDefaultPaise;

  /// Exactly 1–2 short lines.
  final List<String> reasonLines;

  /// Why this option lost, e.g. "Monthly cap used up". Null for the winner.
  final String? whyNot;
  final List<WorkingLine> working;
  final String? offerLabel;
  final int? extraDaysToPay;
  final bool completesMilestone;
}

class Recommendation {
  const Recommendation({
    required this.best,
    required this.others,
    required this.catalogueVersion,
    required this.checkedAt,
    this.sources = const [],
    this.note,
  });

  final PayOption best;

  /// Ranked, best first. others.first is the runner-up.
  final List<PayOption> others;
  final String catalogueVersion;
  final DateTime checkedAt;
  final List<Uri> sources;

  /// A caveat to show with the suggestion, e.g. "Rewards likely: the bank may
  /// see a different merchant code." Null when there is nothing to add.
  final String? note;
}

/// A period in which spend on a card counts towards a reward or fee waiver, for
/// asking "how much have you spent so far?".
class SpendPeriod {
  const SpendPeriod({
    required this.period,
    required this.startsOn,
    required this.endsOn,
    required this.spentPaise,
    required this.unlocks,
    this.enteredOn,
  });

  final MilestonePeriod period;
  final DateTime startsOn;

  /// Last day that counts.
  final DateTime endsOn;

  /// Spend so far: the user's own figure plus payments since, or what Clutch tracked.
  final int spentPaise;

  /// What this spend leads to, e.g. "₹4,500 annual fee waived". Never empty.
  final List<String> unlocks;

  /// When the user last entered a figure for this period. Null: Clutch's own total.
  final DateTime? enteredOn;
}

class MilestoneStatus {
  const MilestoneStatus({
    required this.cardId,
    required this.cardLabel,
    required this.rewardLabel,
    required this.spentPaise,
    required this.thresholdPaise,
    required this.endsOn,
    required this.onTrack,
    this.weeklyNeededPaise,
    this.paymentsDone,
    this.paymentsNeeded,
    this.minPaymentPaise,
  });

  /// Payment-count milestones ("4 payments of ₹1,500+ a month"): when
  /// [paymentsNeeded] is set, [spentPaise] and [thresholdPaise] are 0 and the
  /// UI shows "2 of 4 payments of ₹1,500+".
  final int? paymentsDone;
  final int? paymentsNeeded;
  final int? minPaymentPaise;

  final String cardId;
  final String cardLabel;
  final String rewardLabel;
  final int spentPaise;
  final int thresholdPaise;
  final DateTime endsOn;
  final bool onTrack;
  final int? weeklyNeededPaise;

  bool get isCount => paymentsNeeded != null;

  int get remainingCount {
    final need = paymentsNeeded;
    if (need == null) return 0;
    return (need - (paymentsDone ?? 0)).clamp(0, need);
  }

  bool get isComplete => isCount ? remainingCount == 0 : remainingPaise == 0;

  int get remainingPaise =>
      (thresholdPaise - spentPaise).clamp(0, thresholdPaise);

  double get progress {
    final need = paymentsNeeded;
    if (need != null) {
      return need <= 0
          ? 0
          : ((paymentsDone ?? 0) / need).clamp(0, 1).toDouble();
    }
    return thresholdPaise == 0
        ? 0
        : (spentPaise / thresholdPaise).clamp(0, 1).toDouble();
  }
}

class CapStatus {
  const CapStatus({
    required this.cardId,
    required this.label,
    required this.usedPaise,
    required this.limitPaise,
    required this.resetsOn,
  });

  final String cardId;
  final String label;
  final int usedPaise;
  final int limitPaise;
  final DateTime resetsOn;
}

class CategoryPick {
  const CategoryPick({
    required this.category,
    required this.cardLabel,
    required this.rateLabel,
    this.bank,
    this.switchedRecently = false,
  });

  final SpendCategory category;
  final String cardLabel;
  final String? bank;
  final String rateLabel;
  final bool switchedRecently;
}

class ClutchAlert {
  const ClutchAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.deepLink,
    required this.createdAt,
    this.impactPaisePerYear,
    this.topic,
  });

  final String id;
  final AlertKind kind;
  final String title;
  final String body;
  final String actionLabel;

  /// go_router location, e.g. '/bank-change/hdfc-millennia-2027-01'.
  final String deepLink;
  final DateTime createdAt;
  final int? impactPaisePerYear;

  /// Finer type than [kind] (e.g. statementReady, autopayTomorrow). Null = same as kind.
  final AlertTopic? topic;
}

class DashboardSummary {
  const DashboardSummary({
    required this.savedThisMonthPaise,
    required this.savedThisYearPaise,
    required this.savedTodayPaise,
    required this.todaysBest,
    required this.topAlerts,
    this.nextMilestone,
    this.recentTransactions = const [],
  });

  final int savedThisMonthPaise;
  final int savedThisYearPaise;
  final int savedTodayPaise;
  final MilestoneStatus? nextMilestone;
  final List<CategoryPick> todaysBest;
  final List<ClutchAlert> topAlerts;

  /// Latest payments for the Home "recent payments" list (newest first).
  final List<Transaction> recentTransactions;
}

class RuleDiff {
  const RuleDiff({
    required this.label,
    required this.before,
    required this.after,
  });

  final String label;
  final String before;
  final String after;
}

class BankChange {
  const BankChange({
    required this.id,
    required this.cardLabel,
    required this.headline,
    required this.effectiveOn,
    required this.impactPaisePerYear,
    required this.basis,
    required this.diffs,
    required this.actions,
    required this.sourceUrl,
    required this.verifiedAt,
  });

  final String id;
  final String cardLabel;
  final String headline;
  final DateTime effectiveOn;
  final int impactPaisePerYear;

  /// e.g. "From your last 90 days: about ₹2,670 a month on these stores."
  final String basis;
  final List<RuleDiff> diffs;
  final List<ChangeAction> actions;
  final Uri sourceUrl;
  final DateTime verifiedAt;
}

class ChangeAction {
  const ChangeAction({
    required this.title,
    required this.caption,
    this.savesPaisePerYear,
    this.recommended = false,
  });

  final String title;
  final String caption;
  final int? savesPaisePerYear;
  final bool recommended;
}

class OfferSummary {
  const OfferSummary({
    required this.id,
    required this.merchant,
    required this.bank,
    required this.headline,
    required this.validTo,
    required this.eligibleCardLabels,
    required this.sourceUrl,
    required this.checkedAt,
    this.minSpendPaise,
    this.maxDiscountPaise,
    this.yourSpendPaise = 0,
  });

  final String id;
  final String merchant;
  final String bank;
  final String headline;
  final DateTime validTo;
  final List<String> eligibleCardLabels;
  final int? minSpendPaise;
  final int? maxDiscountPaise;
  final Uri sourceUrl;
  final DateTime checkedAt;

  /// What the user spent at this merchant in the last 90 days (for ranking).
  final int yourSpendPaise;
}

class InsightsSummary {
  const InsightsSummary({
    required this.period,
    required this.spendPaise,
    required this.rewardsPaise,
    required this.savedPaise,
    required this.missedPaise,
    required this.byCategory,
    required this.byCard,
    required this.atRiskPaise,
    this.extraDaysToPay = 0,
  });

  final Period period;
  final int spendPaise;
  final int rewardsPaise;
  final int savedPaise;
  final int missedPaise;
  final Map<SpendCategory, int> byCategory;
  final Map<String, int> byCard;

  /// Card checkup: unwaived fees + points at risk + milestone value off pace.
  final int atRiskPaise;
  final int extraDaysToPay;

  double get effectiveRewardRate =>
      spendPaise == 0 ? 0 : rewardsPaise / spendPaise;
}

/// What the Android home-screen widgets show.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.picks,
    required this.savedThisMonthPaise,
    required this.updatedAt,
    this.nextMilestone,
    this.nextDueLabel,
    this.nextDuePaise,
    this.topAlertTitle,
    this.hideAmounts = false,
  });

  /// The app is locked with a PIN or fingerprint: the home screen isn't, so no
  /// amount may show there.
  final bool hideAmounts;

  final List<CategoryPick> picks;
  final int savedThisMonthPaise;
  final MilestoneStatus? nextMilestone;
  final String? nextDueLabel;
  final int? nextDuePaise;
  final String? topAlertTitle;
  final DateTime updatedAt;
}

/// The tester's login (SPEC §1.4). The email isn't verified, so nothing private
/// is ever shown from the server.
class ClutchAccount {
  const ClutchAccount({required this.email, required this.sharesUsage});

  final String email;

  /// Whether usage counts (never spending) are sent.
  final bool sharesUsage;
}

/// Counts for the pilot ("Share my pilot stats"). No merchants, no amounts.
class PilotStats {
  const PilotStats({
    required this.checksLast7Days,
    required this.suggestionsShown,
    required this.paymentsConfirmed,
    required this.suggestionsFollowed,
    required this.cards,
    required this.daysActive,
    this.firstUsedOn,
  });

  /// Suggestions shown in the last 7 days (pass mark: 3+ a week).
  final int checksLast7Days;
  final int suggestionsShown;
  final int paymentsConfirmed;

  /// Confirmed payments made with the suggested method.
  final int suggestionsFollowed;
  final int cards;

  /// Distinct days with at least one suggestion.
  final int daysActive;
  final DateTime? firstUsedOn;

  double get followRate =>
      paymentsConfirmed == 0 ? 0 : suggestionsFollowed / paymentsConfirmed;

  /// The text the user shares (WhatsApp / Google Form).
  String get shareText => [
    'Clutch pilot stats',
    'Checks in the last 7 days: $checksLast7Days',
    'Suggestions shown: $suggestionsShown',
    'Payments confirmed: $paymentsConfirmed',
    'Followed the suggestion: $suggestionsFollowed',
    'Cards added: $cards',
    'Days active: $daysActive',
    if (firstUsedOn != null)
      'First used: ${firstUsedOn!.toIso8601String().substring(0, 10)}',
  ].join('\n');
}

/// What was wrong with a suggestion, for "Was this right?".
enum SuggestionProblem {
  /// The discount didn't come off.
  discountMissing,

  /// The rewards or fees were different.
  rewardsWrong,

  /// The shop or app didn't take the card.
  cardNotAccepted,
  other,
}
