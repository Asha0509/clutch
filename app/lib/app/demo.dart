import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';

import '../data/catalogue_store.dart';
import '../data/categoriser_loader.dart';
import '../data/db.dart';
import '../data/platform/sms.dart';
import '../data/real_repository.dart';

/// The real app on sample data: real engine, real catalogue, an in-memory
/// database seeded with a wallet and six months of payments. Nothing is saved.
Future<RealClutchRepository> demoRepository({DateTime? now}) async {
  final db = ClutchDb(NativeDatabase.memory());
  final repo = RealClutchRepository(
    db,
    CatalogueStore(db),
    loadCategoriser: loadCategoriser,
    isDemo: true,
    sms: const NoSms(),
    clock: now == null ? null : () => now,
  );
  await seedDemo(repo, now ?? DateTime.now());
  return repo;
}

UserCard _card(
  String id,
  String catalogueId,
  String bank,
  String name,
  String last4,
  CardNetwork network, {
  required int billingDay,
  required int dueDay,
  required int anniversaryMonth,
  bool isDefault = false,
  bool upiLinked = false,
}) => UserCard(
  id: id,
  catalogueCardId: catalogueId,
  bank: bank,
  name: name,
  last4: last4,
  network: network,
  billingDay: billingDay,
  dueDay: dueDay,
  anniversaryMonth: anniversaryMonth,
  isDefault: isDefault,
  upiLinked: upiLinked,
);

/// Sample wallet: real catalogue cards, made-up holders and history.
Future<void> seedDemo(RealClutchRepository repo, DateTime now) async {
  final cards = [
    _card(
      'd-amazon',
      'icici-amazonpay',
      'ICICI Bank',
      'Amazon Pay',
      '4012',
      CardNetwork.visa,
      billingDay: 22,
      dueDay: 10,
      anniversaryMonth: 6,
      isDefault: true,
    ),
    _card(
      'd-cashback',
      'sbi-cashback',
      'SBI Card',
      'Cashback',
      '7731',
      CardNetwork.visa,
      billingDay: 18,
      dueDay: 7,
      anniversaryMonth: 1,
    ),
    _card(
      'd-myzone',
      'axis-my-zone',
      'Axis Bank',
      'MY Zone',
      '2207',
      CardNetwork.rupay,
      billingDay: 3,
      dueDay: 23,
      anniversaryMonth: 8,
      upiLinked: true,
    ),
    _card(
      'd-swiggy',
      'hdfc-swiggy',
      'HDFC Bank',
      'Swiggy',
      '4321',
      CardNetwork.mastercard,
      billingDay: 10,
      dueDay: 30,
      anniversaryMonth: 3,
    ),
    _card(
      'd-live',
      'hsbc-live-plus',
      'HSBC',
      'Live+',
      '5519',
      CardNetwork.visa,
      billingDay: 25,
      dueDay: 14,
      anniversaryMonth: 11,
    ),
  ];
  for (final c in cards) {
    await repo.saveCard(c);
  }
  await repo.saveAccount(
    const BankAccount(
      id: 'd-savings',
      bank: 'HDFC Bank',
      label: 'HDFC Savings',
      isDefault: true,
    ),
  );

  Merchant m(String name, SpendCategory cat, String mcc) =>
      Merchant(name: name, category: cat, mcc: mcc, confidence: 0.95);
  final swiggy = m('Swiggy', SpendCategory.dining, '5812');
  final amazon = m('Amazon', SpendCategory.electronics, '5399');
  final flipkart = m('Flipkart', SpendCategory.electronics, '5399');
  final bigbasket = m('BigBasket', SpendCategory.grocery, '5411');
  final mart = m('Nilgiris', SpendCategory.grocery, '5411');
  final fuel = m('City Fuels', SpendCategory.fuel, '5541');
  final power = m('BESCOM', SpendCategory.utilities, '4900');
  final cafe = m('Third Wave Coffee', SpendCategory.dining, '5814');

  final netflix = m('Netflix', SpendCategory.entertainment, '4899');
  final train = m('IRCTC', SpendCategory.travel, '4112');

  // One 60-day stretch: (days ago, rupees, merchant, method, channel)
  final history = <(int, int, Merchant, String, PayChannel)>[
    (58, 2400, amazon, 'd-amazon', PayChannel.online),
    (55, 640, swiggy, 'd-swiggy', PayChannel.online),
    (52, 3100, bigbasket, 'd-live', PayChannel.online),
    (49, 2500, fuel, 'd-cashback', PayChannel.cardTap),
    (45, 1850, power, 'd-amazon', PayChannel.online),
    (41, 4999, flipkart, 'd-cashback', PayChannel.online),
    (38, 520, swiggy, 'd-swiggy', PayChannel.online),
    (34, 860, mart, 'd-myzone', PayChannel.upiQr),
    (30, 12999, amazon, 'd-amazon', PayChannel.online),
    (27, 2750, bigbasket, 'd-live', PayChannel.online),
    (24, 410, cafe, 'd-myzone', PayChannel.upiQr),
    (21, 2200, fuel, 'd-cashback', PayChannel.cardTap),
    (17, 780, swiggy, 'd-swiggy', PayChannel.online),
    (14, 1640, power, 'd-amazon', PayChannel.online),
    (10, 3400, bigbasket, 'd-live', PayChannel.online),
    (7, 690, swiggy, 'd-swiggy', PayChannel.online),
    (5, 1290, mart, 'd-myzone', PayChannel.upiQr),
    (3, 2999, flipkart, 'd-cashback', PayChannel.online),
    (1, 350, cafe, 'd-myzone', PayChannel.upiQr),
  ];
  final all = [
    for (final back in [120, 60, 0])
      for (final (d, r, m, id, ch) in history) (d + back, r, m, id, ch),
    for (var i = 5; i >= 0; i--)
      (2 + 30 * i, 649, netflix, 'd-cashback', PayChannel.online),
    for (final d in [150, 95, 33])
      (d, 2850, train, 'd-amazon', PayChannel.online),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  for (final (days, rupeesAmount, merchant, method, channel) in all) {
    await repo.confirmPayment(
      Purchase(
        amountPaise: rupees(rupeesAmount),
        merchant: merchant,
        channel: channel,
        at: now.subtract(Duration(days: days, hours: 3)),
      ),
      methodId: method,
    );
  }
  await repo.saveEmi(
    Emi(
      id: 'd-emi',
      name: 'Laptop',
      instalmentPaise: 458333,
      instalments: 12,
      firstDueOn: DateTime(now.year, now.month - 4, 5),
      methodId: 'd-live',
      pricePaise: rupees(50000),
      feesPaise: rupees(235),
    ),
  );
}
