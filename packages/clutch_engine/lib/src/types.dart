import 'package:clutch_contract/clutch_contract.dart';

/// What the user can pay with.
class Wallet {
  const Wallet({this.cards = const [], this.accounts = const []});

  final List<UserCard> cards;
  final List<BankAccount> accounts;

  UserCard? card(String id) => cards.where((c) => c.id == id).firstOrNull;
  UserCard? get defaultCard => cards.where((c) => c.isDefault).firstOrNull;
}

/// Method ids: a card's id, or '<accountId>:upi' / ':debit' / ':netbanking'.
String accountMethodId(BankAccount a, MethodKind k) => switch (k) {
  MethodKind.upiFromAccount => '${a.id}:upi',
  MethodKind.debitCard => '${a.id}:debit',
  MethodKind.netBanking => '${a.id}:netbanking',
  MethodKind.creditCard => throw ArgumentError('cards use their own id'),
};

/// A payment the user confirmed ("Paid with HDFC Millennia? Yes").
class ConfirmedPayment {
  const ConfirmedPayment({
    required this.id,
    required this.purchase,
    required this.methodId,
    this.offerId,
    this.direction = TxnDirection.spend,
  });

  final String id;
  final Purchase purchase;

  /// A [UserCard.id] or an account method id (see [accountMethodId]).
  final String methodId;

  /// The catalogue offer that applied, for usage limits.
  final String? offerId;

  /// Spend vs refund/reversal/credit so refunds net off caps and milestones.
  final TxnDirection direction;

  DateTime get at => purchase.at;

  /// Positive for spends; negative for refunds, reversals and credits.
  int get signedAmountPaise => direction == TxnDirection.spend
      ? purchase.amountPaise
      : -purchase.amountPaise;
}

/// What the user says they had already spent on a card in a period, as of
/// [asOf]. It replaces Clutch's own total up to then; later payments add to it,
/// so importing older SMS or statements never counts spend twice.
class SpentSoFar {
  const SpentSoFar({
    required this.cardId,
    required this.period,
    required this.periodStart,
    required this.amountPaise,
    required this.asOf,
  });

  final String cardId;
  final MilestonePeriod period;

  /// Only counts for the period that starts here, so it lapses on its own when
  /// the period ends or the card's renewal month is changed.
  final DateTime periodStart;
  final int amountPaise;
  final DateTime asOf;
}

/// Everything the tracker knows. Caps, milestones and offer use are derived
/// from [payments] on demand.
// ponytail: recomputed from the full log each time; fine for one person's
// payments (hundreds a year). Add per-cycle snapshots if it ever gets slow.
class TrackerState {
  const TrackerState({this.payments = const [], this.spentSoFar = const []});

  /// Oldest first.
  final List<ConfirmedPayment> payments;

  /// At most one per card and period.
  final List<SpentSoFar> spentSoFar;

  Iterable<ConfirmedPayment> forMethod(String methodId) =>
      payments.where((p) => p.methodId == methodId);
}

/// The merchant categoriser (Phase 5). Null when it can't tell.
typedef Categoriser =
    ({SpendCategory category, double confidence})? Function(String name);
