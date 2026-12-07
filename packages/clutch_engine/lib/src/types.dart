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

/// Everything the tracker knows. Caps, milestones and offer use are derived
/// from [payments] on demand.
// ponytail: recomputed from the full log each time; fine for one person's
// payments (hundreds a year). Add per-cycle snapshots if it ever gets slow.
class TrackerState {
  const TrackerState({this.payments = const []});

  /// Oldest first.
  final List<ConfirmedPayment> payments;

  Iterable<ConfirmedPayment> forMethod(String methodId) =>
      payments.where((p) => p.methodId == methodId);
}

/// The merchant categoriser (Phase 5). Null when it can't tell.
typedef Categoriser =
    ({SpendCategory category, double confidence})? Function(String name);
