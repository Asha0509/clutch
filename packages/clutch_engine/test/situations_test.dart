import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

// Everyday payments on the card data the app ships, with the answer worked out
// by hand from the banks' rules (docs/situations.md), not copied from the engine.
// A bank changes a rule: work the answer out again, then change it here.
final cat = Catalogue.fromJson(
  jsonDecode(File('../../app/lib/data/seed/catalogue.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// A Wednesday after the December offers have ended.
final now = DateTime(2027, 1, 13, 18);

UserCard card(String id, {bool prime = true}) => UserCard(
  id: id,
  catalogueCardId: id,
  bank: id.split('-').first,
  name: id,
  last4: '0000',
  network: id == 'axis-my-zone' ? CardNetwork.rupay : CardNetwork.visa,
  billingDay: 1,
  dueDay: 20,
  anniversaryMonth: 3,
  upiLinked: id == 'axis-my-zone',
  conditionsOff: prime ? const {} : const {'amazon_prime'},
);

Merchant shop(String name, SpendCategory c, String mcc, {String? upi}) =>
    Merchant(name: name, category: c, mcc: mcc, confidence: 0.95, upiId: upi);

final amazon = shop('Amazon', SpendCategory.electronics, '5399');
final swiggy = shop('Swiggy', SpendCategory.dining, '5812');
final grocer = shop('Corner Supermarket', SpendCategory.grocery, '5411');
final power = shop('State Electricity', SpendCategory.utilities, '4900');
final clothes = shop('Clothing Shop', SpendCategory.fashion, '5651');

void main() {
  void situation(
    String what,
    List<String> cards,
    Merchant m,
    int amount,
    PayChannel ch,
    String best,
    num rupeesBack, {
    bool prime = true,
    bool account = false,
    bool wholeValue = false,
    List<(String, Merchant, int, PayChannel)> earlier = const [],
    List<SpentSoFar> spent = const [],
  }) => test(what, () {
    final r = recommend(
      Purchase(amountPaise: rupees(amount), merchant: m, channel: ch, at: now),
      Wallet(
        cards: [for (final c in cards) card(c, prime: prime)],
        accounts: [
          if (account)
            const BankAccount(id: 'bank', bank: 'HDFC Bank', label: 'Savings'),
        ],
      ),
      TrackerState(
        payments: [
          for (final (i, (id, shop, amt, c)) in earlier.indexed)
            ConfirmedPayment(
              id: 'e$i',
              purchase: Purchase(
                amountPaise: rupees(amt),
                merchant: shop,
                channel: c,
                at: DateTime(2027, 1, 5),
              ),
              methodId: id,
            ),
        ],
        spentSoFar: spent,
      ),
      cat,
      now,
    );
    final all = [r.best, ...r.others];
    final why = [
      for (final o in all)
        '${o.methodId} ${o.valuePaise} '
            '${[for (final w in o.working) '${w.label}=${w.amountPaise}']} ${o.whyNot ?? ''}',
    ].join('\n');
    expect(r.best.methodId, startsWith(best), reason: why);
    // Rewards only: progress towards a milestone or fee waiver comes on top.
    final got = [
      for (final w in r.best.working)
        if (wholeValue ||
            !w.label.startsWith(RegExp('Milestone|Toward|Fuel surcharge')))
          w.amountPaise,
    ].fold(0, (a, b) => a + b);
    expect(got, (rupeesBack * 100).round(), reason: why);
  });

  const online = PayChannel.online;
  const tap = PayChannel.cardTap;
  const qr = PayChannel.upiQr;

  situation(
    '1 Swiggy ₹600: 10% card',
    ['hdfc-swiggy', 'sbi-cashback', 'icici-amazonpay'],
    swiggy,
    600,
    online,
    'hdfc-swiggy',
    60,
  );
  situation(
    '2 Swiggy ₹200: under the ₹249 minimum',
    ['hdfc-swiggy', 'sbi-cashback', 'icici-amazonpay'],
    swiggy,
    200,
    online,
    'sbi-cashback',
    10,
  );
  situation(
    '3 Amazon with Prime',
    ['icici-amazonpay', 'hsbc-live-plus'],
    amazon,
    3000,
    online,
    'icici-amazonpay',
    150,
  );
  situation(
    '4 Amazon without Prime',
    ['icici-amazonpay', 'sbi-cashback'],
    amazon,
    3000,
    online,
    'sbi-cashback',
    150,
    prime: false,
  );
  situation(
    '5 Supermarket',
    ['hsbc-live-plus', 'sbi-cashback'],
    grocer,
    2500,
    tap,
    'hsbc-live-plus',
    250,
  );
  situation(
    '6 Supermarket, monthly limit used up',
    ['hsbc-live-plus', 'axis-ace'],
    grocer,
    2500,
    tap,
    'axis-ace',
    37.5,
    earlier: [('hsbc-live-plus', grocer, 12000, tap)],
  );
  situation(
    '7 Electricity on a card that pays for it',
    ['hsbc-live-plus', 'sbi-cashback'],
    power,
    1850,
    online,
    'hsbc-live-plus',
    185,
  );
  situation(
    '8 Electricity, the Amazon card excludes it',
    ['icici-amazonpay', 'idfc-first-classic'],
    power,
    2000,
    online,
    'idfc-first-classic',
    2.5,
  );
  situation(
    '9 BPCL pump',
    ['sbi-bpcl-octane', 'hdfc-swiggy'],
    shop('BPCL', SpendCategory.fuel, '5541'),
    2000,
    tap,
    'sbi-bpcl-octane',
    125,
  );
  situation(
    '10 Jewellery: most cards give nothing',
    ['hdfc-millennia', 'axis-ace', 'sbi-cashback'],
    shop('Jeweller', SpendCategory.other, '5944'),
    20000,
    tap,
    'hdfc-millennia',
    200,
  );
  situation(
    '11 Rent: every card charges a fee',
    ['sbi-cashback', 'axis-ace'],
    shop('Landlord', SpendCategory.rent, '6513'),
    20000,
    online,
    'bank',
    0,
    account: true,
  );
  situation(
    '12 Shop QR with a RuPay credit card',
    ['axis-my-zone', 'sbi-cashback'],
    shop('Kirana', SpendCategory.grocery, '5411', upi: 'kirana@ybl'),
    600,
    qr,
    'axis-my-zone',
    2.4,
    account: true,
  );
  situation(
    '13 QR of a person: no credit card',
    ['axis-my-zone'],
    const Merchant(
      name: 'Ravi',
      category: SpendCategory.other,
      mcc: '0000',
      upiId: 'ravi@ybl',
      confidence: 0.95,
    ),
    600,
    qr,
    'bank',
    0,
    account: true,
  );
  situation(
    '14 Restaurant',
    ['sbi-bpcl-octane', 'idfc-first-classic', 'axis-ace'],
    shop('Family Restaurant', SpendCategory.dining, '5812'),
    2000,
    tap,
    'sbi-bpcl-octane',
    50,
  );
  situation(
    '15 Myntra',
    ['axis-flipkart', 'sbi-cashback'],
    shop('Myntra', SpendCategory.fashion, '5651'),
    3000,
    online,
    'axis-flipkart',
    225,
  );
  situation(
    '16 Flipkart',
    ['axis-flipkart', 'icici-amazonpay'],
    shop('Flipkart', SpendCategory.electronics, '5399'),
    3000,
    online,
    'axis-flipkart',
    150,
  );
  situation(
    '17 Uber',
    ['hdfc-millennia', 'axis-flipkart'],
    shop('Uber', SpendCategory.travel, '4121'),
    400,
    online,
    'hdfc-millennia',
    20,
  );
  situation(
    '18 Online clothes, SBI limit used up',
    ['sbi-cashback', 'axis-ace'],
    clothes,
    4000,
    online,
    'axis-ace',
    60,
    earlier: [('sbi-cashback', clothes, 40000, online)],
  );
  situation(
    '19 Train ticket: SBI Cashback excludes railways',
    ['sbi-cashback', 'axis-ace'],
    shop('IRCTC', SpendCategory.travel, '4112'),
    2000,
    online,
    'axis-ace',
    30,
  );
  // 12 points × 33 paise (the app's rounding of ₹0.3333) + the ₹4,500 fee.
  situation(
    '20 Amex ₹500 short of its fee waiver',
    ['amex-mrcc', 'hsbc-live-plus'],
    clothes,
    600,
    tap,
    'amex-mrcc',
    4503.96,
    wholeValue: true,
    spent: [
      SpentSoFar(
        cardId: 'amex-mrcc',
        period: MilestonePeriod.feeYear,
        periodStart: DateTime(2026, 3),
        amountPaise: rupees(149500),
        asOf: DateTime(2027, 1, 10),
      ),
    ],
  );
}
