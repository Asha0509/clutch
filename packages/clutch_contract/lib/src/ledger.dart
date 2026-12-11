// Contract v1 (docs/SPEC.md): transactions, statements, subscriptions,
// autopays, benefits, card detail, spends, insights and data sources.
// Additive only: new types and fields, never new values on existing enums.

import 'models.dart';

enum TxnDirection { spend, refund, reversal, credit }

enum TxnSource { sms, statement, manual, clutch }

/// One money movement on a card or bank account.
class Transaction {
  const Transaction({
    required this.id,
    required this.at,
    required this.amountPaise,
    required this.merchant,
    required this.category,
    required this.methodId,
    this.direction = TxnDirection.spend,
    this.source = TxnSource.manual,
    this.rawMerchant,
    this.mcc,
    this.last4,
    this.refNo,
    this.excluded = false,
    this.splitOfId,
    this.note,
    this.rewardsPaise = 0,
    this.savedPaise = 0,
    this.methodLabel,
    this.tag = SpendTag.personal,
    this.needsCheck = false,
    this.refundOfId,
  });

  final String id;
  final DateTime at;

  /// Always positive; [direction] says which way it went.
  final int amountPaise;

  /// Normalised store name ("Amazon"), from [rawMerchant] ("AMAZON PAY INDIA PVT").
  final String merchant;
  final SpendCategory category;

  /// A [UserCard.id] or an account method id ('<accountId>:upi' / ':debit' / ':netbanking').
  final String methodId;
  final TxnDirection direction;
  final TxnSource source;
  final String? rawMerchant;
  final String? mcc;
  final String? last4;
  final String? refNo;

  /// Marked personal or not a spend: left out of totals, caps and milestones.
  final bool excluded;

  /// Set on the parts of a split transaction.
  final String? splitOfId;
  final String? note;

  /// Estimated rewards under the card's rules on that date.
  final int rewardsPaise;

  /// Saved versus the default card (Clutch-initiated payments).
  final int savedPaise;

  /// "HDFC Millennia ••1234", or "HDFC card ••5678 (not added)" for a card
  /// seen only in SMS. Filled by the repository.
  final String? methodLabel;

  /// Change it with `setTransactionTag`; `updateTransaction` leaves it alone.
  final SpendTag tag;

  /// Positive for spends, negative for refunds, reversals and credits.
  /// Clutch wasn't sure about this payment and asked (see
  /// `watchPaymentQuestions`). Counted the most likely way until answered.
  final bool needsCheck;

  /// A refund: the purchase it gives money back for. Its month is the
  /// purchase's month, so a refund never makes a later month negative.
  final String? refundOfId;

  int get signedPaise =>
      direction == TxnDirection.spend ? amountPaise : -amountPaise;
}

/// What Clutch is asking about a payment it wasn't sure of.
enum PaymentQuestionKind {
  /// A bank debit with the same amount as a card's credit: the card bill?
  cardBill,

  /// Money in on a card or account that doesn't say what it is: a refund?
  refundOrNot,

  /// A refund that fits more than one purchase: which one?
  refundFor,

  /// A statement row whose direction the balance didn't settle.
  moneyInOrOut,

  /// A payee Clutch doesn't know: what was it? Answered once per payee.
  whatIsPayee,
}

class QuestionChoice {
  const QuestionChoice({required this.id, required this.label});

  /// Pass to `answerPaymentQuestion`.
  final String id;
  final String label;
}

/// One question for the user, with tap answers. Show [text] as is; every
/// amount in it is already formatted.
class PaymentQuestion {
  const PaymentQuestion({
    required this.id,
    required this.kind,
    required this.text,
    required this.choices,
    required this.transactionIds,
    required this.at,
  });
  final String id;
  final PaymentQuestionKind kind;
  final String text;
  final List<QuestionChoice> choices;

  /// The payments the answer applies to (all of a payee's for [whatIsPayee]).
  final List<String> transactionIds;
  final DateTime at;
}

enum StatementProblem {
  /// Protected, and no saved password opens it.
  password,

  /// The statement doesn't show which of the user's cards it is for.
  whichCard,
  unreadable,
}

/// One file of a batch import.
class StatementImport {
  const StatementImport({
    required this.id,
    required this.number,
    this.cardId,
    this.accountId,
    this.added = 0,
    this.problem,
  });

  final String id;

  /// 1, 2, 3… in the order picked: "Statement 2". File names aren't kept, they
  /// can hold card numbers.
  final int number;

  /// The card it was read into, when done.
  final String? cardId;

  /// New transactions.
  /// Set instead of [cardId] for a bank account statement.
  final String? accountId;

  final int added;

  /// Null = done.
  final StatementProblem? problem;
}

/// What a payment was for.
enum SpendTag { personal, work, savings }

/// Filters for the Transactions screen. Empty or null = no filter.
class TransactionQuery {
  const TransactionQuery({
    this.methodIds = const [],
    this.categories = const [],
    this.from,
    this.to,
    this.minPaise,
    this.maxPaise,
    this.text,
    this.includeExcluded = true,
  });

  final List<String> methodIds;
  final List<SpendCategory> categories;
  final DateTime? from;
  final DateTime? to;
  final int? minPaise;
  final int? maxPaise;

  /// Matches merchant, raw merchant or note.
  final String? text;
  final bool includeExcluded;
}

/// A card statement, from SMS or a PDF.
class Statement {
  const Statement({
    required this.cardId,
    required this.statementDate,
    required this.dueDate,
    required this.totalDuePaise,
    this.minDuePaise,
    this.pointsBalance,
    this.paidOn,
  });

  final String cardId;
  final DateTime statementDate;
  final DateTime dueDate;
  final int totalDuePaise;
  final int? minDuePaise;
  final int? pointsBalance;
  final DateTime? paidOn;
}

/// One statement cycle: points Clutch predicted vs what the statement shows.
class AccuracyCycle {
  const AccuracyCycle({
    required this.from,
    required this.to,
    required this.predictedPoints,
    required this.statementPoints,
  });

  /// Previous statement date (exclusive) to this statement date (inclusive).
  final DateTime from;
  final DateTime to;
  final int predictedPoints;

  /// Change in the statement points balance over the cycle.
  final int statementPoints;

  int get differencePoints => predictedPoints - statementPoints;
}

/// How close Clutch's points estimate is to the bank's statements, per card.
class PointsAccuracy {
  const PointsAccuracy({required this.cardId, this.cycles = const []});

  final String cardId;

  /// Comparable cycles only (oldest first): cycles where the balance fell
  /// (redemption or expiry) are left out.
  final List<AccuracyCycle> cycles;

  int get predictedPoints => cycles.fold(0, (a, c) => a + c.predictedPoints);
  int get statementPoints => cycles.fold(0, (a, c) => a + c.statementPoints);

  /// Total absolute difference as basis points of statement points
  /// (100 bp = 1%); null without a comparable cycle that earned points.
  int? get errorBp {
    if (statementPoints <= 0) return null;
    final diff = cycles.fold(0, (a, c) => a + c.differencePoints.abs());
    return diff * 10000 ~/ statementPoints;
  }
}

enum Cadence { weekly, monthly, quarterly, yearly }

/// A recurring charge detected from transactions.
class Subscription {
  const Subscription({
    required this.id,
    required this.merchant,
    required this.amountPaise,
    required this.cadence,
    required this.nextChargeOn,
    required this.methodId,
    this.lastChargedOn,
    this.category = SpendCategory.entertainment,
    this.cancelTip,
    this.stillUsing,
  });

  /// The user's answer to "Still using it?" (`answerSubscription`). Null: not
  /// asked yet, or asked over six months ago, so ask.
  final bool? stillUsing;

  final String id;
  final String merchant;
  final int amountPaise;
  final Cadence cadence;
  final DateTime nextChargeOn;
  final String methodId;
  final DateTime? lastChargedOn;
  final SpendCategory category;
  final String? cancelTip;

  int get yearlyCostPaise => switch (cadence) {
    Cadence.weekly => amountPaise * 52,
    Cadence.monthly => amountPaise * 12,
    Cadence.quarterly => amountPaise * 4,
    Cadence.yearly => amountPaise,
  };
}

/// A loan or purchase paid in monthly instalments, entered by the user.
/// Facts only: what is left and what it costs in all.
class Emi {
  const Emi({
    required this.id,
    required this.name,
    required this.instalmentPaise,
    required this.instalments,
    required this.firstDueOn,
    this.methodId,
    this.pricePaise,
    this.feesPaise = 0,
  });

  final String id;

  /// "iPhone", "Bike loan". The store or lender's name links its payments.
  final String name;
  final int instalmentPaise;

  /// How many in all.
  final int instalments;
  final DateTime firstDueOn;

  /// The card or account it is paid from.
  final String? methodId;

  /// The price, or the amount borrowed. Null if not known: then the extra cost
  /// can't be shown.
  final int? pricePaise;

  /// Processing fee and other one-off charges, with GST.
  final int feesPaise;

  /// Due date of instalment [n] (0 = first), on the last day in short months.
  DateTime dueOn(int n) {
    final last = DateTime(firstDueOn.year, firstDueOn.month + n + 1, 0);
    return DateTime(
      last.year,
      last.month,
      firstDueOn.day < last.day ? firstDueOn.day : last.day,
    );
  }

  DateTime get endsOn => dueOn(instalments - 1);

  /// Instalments due before [now]'s day, taken as paid.
  int paidBy(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var n = 0;
    while (n < instalments && dueOn(n).isBefore(today)) {
      n++;
    }
    return n;
  }

  int leftOn(DateTime now) => instalments - paidBy(now);
  bool isOver(DateTime now) => leftOn(now) == 0;
  DateTime? nextDueOn(DateTime now) => isOver(now) ? null : dueOn(paidBy(now));
  int leftToPayPaise(DateTime now) => leftOn(now) * instalmentPaise;
  int get totalPaise => instalmentPaise * instalments + feesPaise;

  /// Interest and fees: what it costs above the price. Null without a price.
  int? get extraCostPaise =>
      pricePaise == null ? null : totalPaise - pricePaise!;
}

enum AutopayStatus { active, paused, cancelled }

/// An e-mandate / standing instruction, from mandate SMS.
class Autopay {
  const Autopay({
    required this.id,
    required this.payee,
    required this.methodId,
    this.maxAmountPaise,
    this.cadence,
    this.nextDebitOn,
    this.registeredOn,
    this.status = AutopayStatus.active,
  });

  final String id;
  final String payee;
  final String methodId;
  final int? maxAmountPaise;
  final Cadence? cadence;
  final DateTime? nextDebitOn;
  final DateTime? registeredOn;
  final AutopayStatus status;
}

enum BenefitKind { lounge, insurance, fuelWaiver, movies, dining, golf, other }

/// A benefit a card gives, with what's left of it.
class Benefit {
  const Benefit({
    required this.id,
    required this.cardId,
    required this.kind,
    required this.title,
    this.detail,
    this.entitlementCount,
    this.used = 0,
    this.valuePaise,
    this.resetsOn,
    this.claimSoon = false,
    this.affinity = 0,
  });

  final String id;
  final String cardId;
  final BenefitKind kind;
  final String title;
  final String? detail;

  /// Uses per period (e.g. 2 lounge visits a quarter). Null = not counted.
  final int? entitlementCount;
  final int used;
  final int? valuePaise;
  final DateTime? resetsOn;

  /// Worth claiming soon (uses left that reset soon, or a reward close to unlocking).
  final bool claimSoon;

  /// 0–1: how much the user's spending suggests they'd use it.
  final double affinity;

  int? get remaining => entitlementCount == null
      ? null
      : (entitlementCount! - used).clamp(0, 1 << 20);
}

/// Everything on the Card detail screen.
class CardDetail {
  const CardDetail({
    required this.card,
    required this.spentThisCyclePaise,
    required this.cycleStart,
    required this.cycleEnd,
    required this.nextDueDate,
    this.duePaise,
    this.statements = const [],
    this.milestones = const [],
    this.caps = const [],
    this.estimatedPoints,
    this.statementPoints,
    this.pointsValuePaise,
    this.benefits = const [],
    this.feeDueOn,
    this.annualFeePaise,
    this.changes = const [],
    this.rulesKnown = true,
    this.accuracy,
    this.asksRenewalMonth = true,
    this.pointsExpiryMonths,
  });

  final UserCard card;

  /// False for a lifetime-free card with no yearly milestone of its own: hide
  /// the renewal month when editing (and [feeDueOn] is null).
  final bool asksRenewalMonth;

  /// How long points last, from the bank's terms: months from the day they
  /// are credited; 0 = never while the card is active; null = not known.
  final int? pointsExpiryMonths;

  /// Predicted vs statement points (null for cashback cards or before two
  /// statements with a points balance).
  final PointsAccuracy? accuracy;

  /// False for an "Other card" (or one the catalogue no longer lists): Clutch
  /// tracks it but has no earn rules, so it can't suggest it.
  final bool rulesKnown;

  /// Amount due on [nextDueDate]: last statement total, else what Clutch tracked.
  final int? duePaise;
  final DateTime nextDueDate;
  final DateTime cycleStart;
  final DateTime cycleEnd;
  final int spentThisCyclePaise;
  final List<Statement> statements;

  /// Milestones and the fee-waiver target (see [MilestoneStatus]).
  final List<MilestoneStatus> milestones;
  final List<CapStatus> caps;
  final int? estimatedPoints;
  final int? statementPoints;
  final int? pointsValuePaise;
  final List<Benefit> benefits;
  final DateTime? feeDueOn;
  final int? annualFeePaise;
  final List<BankChange> changes;

  List<Benefit> get claimSoon => [
    for (final b in benefits)
      if (b.claimSoon) b,
  ];

  List<Benefit> get useMost =>
      [...benefits]..sort((a, b) => b.affinity.compareTo(a.affinity));
}

class MerchantTotal {
  const MerchantTotal({
    required this.merchant,
    required this.totalPaise,
    required this.count,
  });

  final String merchant;
  final int totalPaise;
  final int count;
}

class MonthTotal {
  const MonthTotal({required this.month, required this.totalPaise});

  /// First day of the month.
  final DateTime month;
  final int totalPaise;
}

/// The Spends dashboard for a date range.
class SpendsSummary {
  const SpendsSummary({
    required this.from,
    required this.to,
    required this.totalPaise,
    this.byCategory = const {},
    this.byMethod = const {},
    this.byMonth = const [],
    this.highest = const [],
    this.lowest = const [],
    this.topMerchants = const [],
    this.subscriptionsYearlyPaise = 0,
    this.autopayCount = 0,
    this.cashWithdrawalsPaise = 0,
    this.refundsPaise = 0,
    this.spentPaise = 0,
    this.previousPeriodSpendPaise,
    this.byMethodCategory = const {},
    this.fixedPaise = 0,
    this.variablePaise = 0,
    this.fixedMerchants = const [],
    this.byTag = const {},
    this.emiMonthlyPaise = 0,
  });

  /// Method label → category → spend. Each method adds up to [byMethod].
  final Map<String, Map<SpendCategory, int>> byMethodCategory;

  /// Rent, insurance, education, subscriptions, autopays and EMIs, and what the
  /// user marked as fixed. Refunds are taken off on both sides, so
  /// [fixedPaise] + [variablePaise] = [totalPaise].
  /// Paid out in the period before refunds. [totalPaise] is this minus
  /// [refundsPaise], never below 0: when refunds are higher, say so.
  final int spentPaise;
  final int fixedPaise;
  final int variablePaise;

  /// What counted as fixed, largest first (gross).
  final List<MerchantTotal> fixedMerchants;

  /// Adds up to [totalPaise].
  final Map<SpendTag, int> byTag;

  /// Instalments due every month on running EMIs. Not added to [totalPaise]:
  /// their payments are already in it.
  final int emiMonthlyPaise;

  final DateTime from;
  final DateTime to;

  /// Spends minus refunds, excluding excluded transactions.
  final int totalPaise;

  /// Refunds taken off, like [byMethod] and [byMonth]. Anything with more refunds
  /// than spends is left out.
  final Map<SpendCategory, int> byCategory;

  /// Method label (credit and debit cards, accounts) → spend.
  final Map<String, int> byMethod;
  final List<MonthTotal> byMonth;
  final List<Transaction> highest;
  final List<Transaction> lowest;
  final List<MerchantTotal> topMerchants;
  final int subscriptionsYearlyPaise;
  final int autopayCount;
  final int cashWithdrawalsPaise;
  final int refundsPaise;

  /// Total for the same-length period just before [from], for "vs last month".
  final int? previousPeriodSpendPaise;
}

enum AdviceKind { moveSpend, keep, downgrade, close, betterCard }

/// A recommendation on the Insights screen. Clearly labelled as advice.
class CardAdvice {
  const CardAdvice({
    required this.kind,
    required this.title,
    required this.detail,
    this.cardId,
    this.savesPaisePerYear,
  });

  final AdviceKind kind;
  final String title;
  final String detail;
  final String? cardId;
  final int? savesPaisePerYear;
}

enum RenewalVerdict {
  /// No fee, or already waived.
  free,

  /// Worth more than its fee.
  keep,

  /// Not worth the fee, but their usual spending can still waive it.
  reachWaiver,

  /// Not worth the fee: ask for a waiver or downgrade, or close it.
  askOrClose,

  /// Under two months of payments: no verdict.
  tooEarly,
}

/// Is this card worth its next annual fee, for this person?
class RenewalAdvice {
  const RenewalAdvice({
    required this.cardId,
    required this.verdict,
    required this.renewsOn,
    required this.feePaise,
    this.extraRewardsPaise = 0,
    this.milestonesPaise = 0,
    this.benefitsUsedPaise = 0,
    this.leftToWaivePaise,
    this.daysKnown = 0,
    this.daysNeeded = 60,
  });

  final String cardId;
  final RenewalVerdict verdict;
  final DateTime renewsOn;

  /// With GST. 0 when free or already waived.
  final int feePaise;

  /// A year's rewards above what their other cards give on the same payments.
  final int extraRewardsPaise;

  /// Milestones reached in the current period.
  final int milestonesPaise;

  /// Benefits they checked in over the last year.
  final int benefitsUsedPaise;

  /// Spend left until the fee is waived. Null: the bank has no waiver.
  final int? leftToWaivePaise;
  final int daysKnown;
  final int daysNeeded;

  int get worthPaise => extraRewardsPaise + milestonesPaise + benefitsUsedPaise;

  /// Positive: the card gives more than it costs.
  int get netPaise => worthPaise - feePaise;
}

/// A card the user doesn't hold that would earn them more.
class NewCard {
  const NewCard({
    required this.catalogueCardId,
    required this.label,
    required this.morePaisePerYear,
    required this.feePaisePerYear,
    required this.sourceUrl,
    required this.checkedAt,
    this.feeWaived = false,
    this.joiningFeePaise = 0,
    this.bestFor = const [],
  });

  final String catalogueCardId;
  final String label;

  /// Rewards above the best of their own cards, before the fee.
  final int morePaisePerYear;

  /// With GST; 0 when free or waived.
  final int feePaisePerYear;

  /// The spending moved to it would reach the bank's fee waiver.
  final bool feeWaived;

  /// Once, with GST. Not taken off [netPaisePerYear].
  final int joiningFeePaise;

  /// Where the gain comes from, largest first.
  final List<SpendCategory> bestFor;
  final Uri sourceUrl;
  final DateTime checkedAt;

  int get netPaisePerYear => morePaisePerYear - feePaisePerYear;
}

class NewCards {
  const NewCards({
    this.cards = const [],
    this.daysKnown = 0,
    this.daysNeeded = 60,
    this.paymentsChecked = 0,
  });

  /// At most three, best first. Empty with [enoughHistory]: their own cards
  /// are good enough, say so.
  final List<NewCard> cards;
  final int daysKnown;
  final int daysNeeded;

  /// 0 when there is too little history.
  final int paymentsChecked;
  bool get enoughHistory => paymentsChecked > 0;
}

/// The Insights screen.
class InsightsFeed {
  const InsightsFeed({
    this.changes = const [],
    this.offers = const [],
    this.advice = const [],
    this.atRiskPaise = 0,
  });

  final List<BankChange> changes;

  /// Offers on the user's cards, highest [OfferSummary.yourSpendPaise] first.
  final List<OfferSummary> offers;
  final List<CardAdvice> advice;
  final int atRiskPaise;
}

enum SmsAccess { notAsked, granted, denied, restricted }

/// Where Clutch's data comes from, for onboarding and Settings.
class DataSourceStatus {
  const DataSourceStatus({
    this.sms = SmsAccess.notAsked,
    this.lastSmsImportAt,
    this.importedCount = 0,
    this.unparsedCount = 0,
    this.statementImports = 0,
    this.catalogueVersion,
    this.gmailConnected = false,
    this.lastGmailSyncAt,
  });

  final SmsAccess sms;
  final DateTime? lastSmsImportAt;
  final int importedCount;
  final int unparsedCount;
  final int statementImports;
  final String? catalogueVersion;

  /// Bank emails are read from Gmail (docs/gmail-plan.md).
  final bool gmailConnected;
  final DateTime? lastGmailSyncAt;
}

/// Progress of an SMS history import ("found 214 transactions on 4 cards").
class ImportProgress {
  const ImportProgress({
    required this.scanned,
    required this.total,
    required this.transactions,
    required this.cards,
    this.done = false,
    this.totalPayments = 0,
  });

  final int scanned;
  final int total;

  /// New in this run: 0 when an earlier run (or the import on opening the
  /// app) already saved them. Show [totalPayments] beside it.
  final int transactions;
  final int cards;
  final bool done;

  /// Every payment read from SMS and bank emails so far, earlier runs
  /// included. Set when [done].
  final int totalPayments;
}

/// A Clutch-initiated payment not yet matched to a bank SMS.
class PendingPayment {
  const PendingPayment({
    required this.id,
    required this.purchase,
    required this.suggestedMethodId,
    required this.startedAt,
  });

  final String id;
  final Purchase purchase;
  final String suggestedMethodId;
  final DateTime startedAt;
}

/// A newer APK on the release feed.
class UpdateInfo {
  const UpdateInfo({required this.version, required this.url, this.notes});

  final String version;
  final Uri url;
  final String? notes;
}

/// Finer alert types than [AlertKind] (kept for compatibility).
enum AlertTopic {
  dueDate,
  statementReady,
  renewalFee,
  milestoneClose,
  pointsExpiring,
  capNearlyUsed,
  bankChange,
  autopayTomorrow,
  subscriptionPriceChange,
  paymentUnconfirmed,
}

// --- Contract v1.1: payment confirmation, cards found in SMS, missed
// savings, checkout helper. Additive only.

/// A bank SMS confirmed a payment Clutch started: "Paid with HDFC Millennia ·
/// +₹125 saved".
class PaymentConfirmation {
  const PaymentConfirmation({
    required this.transactionId,
    required this.merchant,
    required this.amountPaise,
    required this.methodLabel,
    required this.at,
    this.savedPaise = 0,
    this.followedSuggestion = true,
  });

  final String transactionId;
  final String merchant;
  final int amountPaise;

  /// The card or account the bank says was used.
  final String methodLabel;
  final DateTime at;

  /// Versus the default card, under the method actually used.
  final int savedPaise;

  /// False when the user paid with something other than the suggestion.
  final bool followedSuggestion;
}

enum DetectedKind { card, account }

/// A card or account seen in bank SMS that isn't in the wallet yet.
class DetectedMethod {
  const DetectedMethod({
    required this.id,
    required this.bank,
    required this.last4,
    required this.kind,
    required this.transactionCount,
    required this.spendPaise,
    required this.lastSeen,
    this.catalogueMatches = const [],
    this.billingDay,
    this.dueDay,
  });

  /// From the bank's statement SMS. Null: not seen, so ask.
  final int? billingDay;
  final int? dueDay;

  final String id;
  final String bank;
  final String last4;
  final DetectedKind kind;
  final int transactionCount;
  final int spendPaise;
  final DateTime lastSeen;

  /// This bank's cards in the catalogue, to pick the variant from.
  final List<CatalogueCardSummary> catalogueMatches;
}

/// One past payment where another of the user's methods would have earned more.
class MissedSaving {
  const MissedSaving({
    required this.transaction,
    required this.usedMethodLabel,
    required this.bestMethodLabel,
    required this.earnedPaise,
    required this.bestPaise,
    required this.reason,
  });

  final Transaction transaction;
  final String usedMethodLabel;
  final String bestMethodLabel;
  final int earnedPaise;
  final int bestPaise;

  /// Short: "5% back on Amazon".
  final String reason;

  int get missedPaise => bestPaise - earnedPaise;
}

/// "Money left on the table": past spends replayed through the recommender.
class MissedSavingsReport {
  const MissedSavingsReport({
    required this.from,
    required this.to,
    required this.transactionsChecked,
    required this.earnedPaise,
    required this.bestPaise,
    this.items = const [],
    this.byBestMethod = const {},
  });

  final DateTime from;
  final DateTime to;
  final int transactionsChecked;

  /// What the user's choices earned, and what the best choice each time would have.
  final int earnedPaise;
  final int bestPaise;

  /// Biggest misses first.
  final List<MissedSaving> items;

  /// Best method label → ₹ missed by not using it ("use Axis Ace at Swiggy").
  final Map<String, int> byBestMethod;

  int get missedPaise => bestPaise - earnedPaise;
}

/// A shopping app the checkout helper can watch.
class CheckoutApp {
  const CheckoutApp({
    required this.packageName,
    required this.label,
    required this.enabled,
  });

  final String packageName;
  final String label;
  final bool enabled;
}

/// The opt-in checkout helper (an Accessibility service, behind a flag).
class CheckoutHelperStatus {
  const CheckoutHelperStatus({
    this.available = false,
    this.serviceOn = false,
    this.apps = const [],
  });

  /// Feature flag: false hides the whole section.
  final bool available;

  /// The user switched it on in Android's Accessibility settings.
  final bool serviceOn;
  final List<CheckoutApp> apps;
}

/// A savings tip (SPEC §1.6): spending in one category above the person's
/// own usual. Compared with themselves, never with others.
class CoachTip {
  const CoachTip({
    required this.id,
    required this.category,
    required this.usualPaise,
    required this.recentPaise,
    required this.cutPerMonthPaise,
    required this.monthsAbove,
  });

  /// Stable per category and month; pass to `answerCoachTip`.
  final String id;
  final SpendCategory category;

  /// Typical month (median of the person's other full months).
  final int usualPaise;

  /// Average of the months above usual.
  final int recentPaise;

  /// How much less a month brings it back to usual.
  final int cutPerMonthPaise;
  int get savePerYearPaise => cutPerMonthPaise * 12;

  /// Of the last 3 full months, how many were above usual (1 = last month only).
  final int monthsAbove;
}

/// Tips, or how far learning has got. [tips] is empty until unlocked.
class CoachState {
  const CoachState({
    this.tips = const [],
    required this.monthsLearned,
    this.monthsNeeded = 3,
    required this.categorisedPercent,
    this.categorisedNeeded = 80,
  });
  final List<CoachTip> tips;
  final int monthsLearned;
  final int monthsNeeded;

  /// Share of the last full months' spend with a known category.
  final int categorisedPercent;
  final int categorisedNeeded;
  bool get unlocked =>
      monthsLearned >= monthsNeeded && categorisedPercent >= categorisedNeeded;
}
