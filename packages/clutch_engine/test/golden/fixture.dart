// Shared fixture for golden tests. The catalogue is fictional ("Testbank"),
// so these tests never change when real bank data changes.
import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';

final Map<String, dynamic> catalogueJson =
    jsonDecode(File('test/fixtures/catalogue_example.json').readAsStringSync())
        as Map<String, dynamic>;

Catalogue catalogue([void Function(Map<String, dynamic> j)? edit]) {
  final j = jsonDecode(jsonEncode(catalogueJson)) as Map<String, dynamic>;
  edit?.call(j);
  return Catalogue.fromJson(j);
}

final cat = catalogue();

/// Friday 11 Dec 2026, 19:40.
final now = DateTime(2026, 12, 11, 19, 40);

/// Testbank Cashback (Visa). Cycle closes on the 10th; due on the 30th; fee year from March.
UserCard cashback({bool isDefault = false, bool paysInFull = false}) =>
    UserCard(
      id: 'cb',
      catalogueCardId: 'testbank-cashback',
      bank: 'Testbank',
      name: 'Cashback',
      last4: '1111',
      network: CardNetwork.visa,
      billingDay: 10,
      dueDay: 30,
      anniversaryMonth: 3,
      isDefault: isDefault,
      paysInFull: paysInFull,
    );

/// Testbank RuPay Points. Cycle closes on the 18th; due on the 7th; fee year from January.
UserCard rupayPoints({bool upiLinked = true, bool isDefault = false}) =>
    UserCard(
      id: 'rp',
      catalogueCardId: 'testbank-rupay-points',
      bank: 'Testbank',
      name: 'RuPay Points',
      last4: '2222',
      network: CardNetwork.rupay,
      billingDay: 18,
      dueDay: 7,
      anniversaryMonth: 1,
      upiLinked: upiLinked,
      isDefault: isDefault,
      paysInFull: false,
    );

/// Otherbank Flat 1.5% (Visa), no fee.
UserCard flat({
  String id = 'fl',
  bool isDefault = false,
  bool paysInFull = false,
  int billingDay = 3,
  int dueDay = 23,
}) => UserCard(
  id: id,
  catalogueCardId: 'otherbank-flat',
  bank: 'Otherbank',
  name: 'Flat',
  last4: '3333',
  network: CardNetwork.visa,
  billingDay: billingDay,
  dueDay: dueDay,
  anniversaryMonth: 8,
  isDefault: isDefault,
  paysInFull: paysInFull,
);

const otherbankSavings = BankAccount(
  id: 'ob',
  bank: 'Otherbank',
  label: 'Otherbank Savings',
);

const amazon = Merchant(
  name: 'Amazon',
  category: SpendCategory.electronics,
  mcc: '5399',
  upiId: 'amazon@apl',
  confidence: 0.95,
);
const croma = Merchant(
  name: 'Croma',
  category: SpendCategory.electronics,
  mcc: '5732',
  confidence: 0.95,
);
const swiggy = Merchant(
  name: 'Swiggy',
  category: SpendCategory.dining,
  mcc: '5812',
  confidence: 0.95,
);
const grocer = Merchant(
  name: 'Local Mart',
  category: SpendCategory.grocery,
  mcc: '5411',
  confidence: 0.9,
);
const landlord = Merchant(
  name: 'Rent Pay',
  category: SpendCategory.rent,
  mcc: '6513',
  confidence: 0.9,
);
const pump = Merchant(
  name: 'City Fuels',
  category: SpendCategory.fuel,
  mcc: '5541',
  confidence: 0.9,
);

Purchase buy(
  num rupeesAmount,
  Merchant m, {
  PayChannel channel = PayChannel.cardTap,
  DateTime? at,
  bool international = false,
}) => Purchase(
  amountPaise: rupees(rupeesAmount),
  merchant: m,
  channel: channel,
  at: at ?? now,
  isInternational: international,
);

var _n = 0;
ConfirmedPayment paid(
  num rupeesAmount,
  Merchant m,
  String methodId,
  DateTime at, {
  String? offerId,
  PayChannel channel = PayChannel.cardTap,
}) => ConfirmedPayment(
  id: 'p${_n++}',
  purchase: buy(rupeesAmount, m, at: at, channel: channel),
  methodId: methodId,
  offerId: offerId,
);

TrackerState history(List<ConfirmedPayment> pays) =>
    TrackerState(payments: [...pays]..sort((a, b) => a.at.compareTo(b.at)));

/// Scores one card for one purchase.
Terms termsFor(
  UserCard card,
  Purchase p, {
  TrackerState s = const TrackerState(),
  Catalogue? c,
  DateTime? at,
}) {
  final cc = c ?? cat;
  return score(
    Method.card(card, cc.card(card.catalogueCardId, at: at ?? p.at)),
    p,
    Wallet(cards: [card]),
    s,
    cc,
    at ?? p.at,
  );
}
