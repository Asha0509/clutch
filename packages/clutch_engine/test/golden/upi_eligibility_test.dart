import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// On a UPI QR only a RuPay credit card that is linked to UPI can pay, and only
// a merchant whose code isn't on NPCI's blocked list.
void main() {
  Recommendation qr(Merchant m, Wallet w) => recommend(
    buy(2000, m, channel: PayChannel.upiQr),
    w,
    const TrackerState(),
    cat,
    now,
  );

  final wallet = Wallet(
    cards: [cashback(), rupayPoints(), flat()],
    accounts: const [otherbankSavings],
  );

  test('the linked RuPay card wins; Visa cards are blocked', () {
    // RuPay: ₹2,000 = 13 blocks × 2 pts = 26 × ₹0.25 = ₹6.50.
    // Fee waiver: no spend yet → chance 0.5: ₹500 × 2,000/50,000 × 0.5 = ₹10.
    final r = qr(grocer, wallet);
    expect(r.best.methodId, 'rp');
    expect(r.best.valuePaise, 1650);
    final byId = {for (final o in r.others) o.methodId: o};
    expect(byId['ob:upi']!.whyNot, 'Earns ₹16 less here');
    expect(byId['cb']!.whyNot, "Visa cards can't be used on UPI");
    expect(byId['fl']!.whyNot, "Visa cards can't be used on UPI");
    expect(byId.containsKey('ob:debit'), isFalse); // no debit card on a QR
  });

  test('RuPay not linked to UPI: bank account wins', () {
    final r = qr(
      grocer,
      Wallet(
        cards: [rupayPoints(upiLinked: false)],
        accounts: const [otherbankSavings],
      ),
    );
    expect(r.best.methodId, 'ob:upi');
    expect(r.others.single.whyNot, 'Not linked to a UPI app');
  });

  test('paying a person: no credit card at all', () {
    const ravi = Merchant(
      name: 'Ravi Kumar',
      category: SpendCategory.other,
      upiId: 'ravi.k@okaxis',
      isPerson: true,
    );
    final r = qr(ravi, wallet);
    expect(r.best.methodId, 'ob:upi');
    expect(r.others.map((o) => o.whyNot).toSet(), {
      "Credit cards can't pay people on UPI",
    });
  });

  test('NPCI-blocked code (6211 securities): RuPay blocked too', () {
    const broker = Merchant(
      name: 'Broker',
      category: SpendCategory.other,
      mcc: '6211',
    );
    final r = qr(broker, wallet);
    expect(r.best.methodId, 'ob:upi');
    expect(
      r.others.firstWhere((o) => o.methodId == 'rp').whyNot,
      "Credit cards can't be used on UPI for this",
    );
  });

  test('person and no bank account: tell the user to pay from their bank', () {
    const ravi = Merchant(
      name: 'Ravi',
      category: SpendCategory.other,
      isPerson: true,
    );
    final r = qr(ravi, Wallet(cards: [cashback()]));
    expect(r.best.methodId, 'upi');
    expect(r.best.reasonLines.first, "Credit cards can't pay people on UPI.");
  });

  test(
    'card tap: debit card is a candidate, UPI is not; online adds net banking',
    () {
      final tap = recommend(
        buy(500, grocer),
        wallet,
        const TrackerState(),
        cat,
        now,
      );
      final ids = {tap.best.methodId, ...tap.others.map((o) => o.methodId)};
      expect(ids, containsAll(['ob:debit', 'cb', 'rp', 'fl']));
      expect(ids, isNot(contains('ob:upi')));

      final online = recommend(
        buy(500, grocer, channel: PayChannel.online),
        wallet,
        const TrackerState(),
        cat,
        now,
      );
      final onlineIds = {
        online.best.methodId,
        ...online.others.map((o) => o.methodId),
      };
      expect(onlineIds, containsAll(['ob:netbanking', 'ob:upi', 'ob:debit']));
    },
  );
}
