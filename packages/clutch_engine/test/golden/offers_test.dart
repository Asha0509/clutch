import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Testbank Croma offer: 5% instant, max ₹3,500, min ₹15,000, Testbank
// Cashback credit only, once per card per month, 1–31 Dec 2026.
// Otherbank Swiggy offer: ₹120 off, debit, online, min ₹500, Sat/Sun only.
void main() {
  test('5% of ₹20,000 = ₹1,000', () {
    expect(termsFor(cashback(), buy(20000, croma)).offerValue, rupees(1000));
  });

  test('capped at the ₹3,500 max discount', () {
    expect(termsFor(cashback(), buy(100000, croma)).offerValue, rupees(3500));
  });

  test('below the ₹15,000 minimum: no offer', () {
    expect(termsFor(cashback(), buy(10000, croma)).offerValue, 0);
  });

  test('already used on this card this month: no offer', () {
    final s = history([
      paid(
        16000,
        croma,
        'cb',
        DateTime(2026, 12, 2),
        offerId: 'testbank-croma-dec',
      ),
    ]);
    expect(termsFor(cashback(), buy(20000, croma), s: s).offerValue, 0);
  });

  test('used last month: still available', () {
    final s = history([
      paid(
        16000,
        croma,
        'cb',
        DateTime(2026, 11, 28),
        offerId: 'testbank-croma-dec',
      ),
    ]);
    expect(
      termsFor(cashback(), buy(20000, croma), s: s).offerValue,
      rupees(1000),
    );
  });

  test('credit card offers do not apply on a UPI QR', () {
    final t = termsFor(
      cashback(),
      buy(20000, croma, channel: PayChannel.upiQr),
    );
    expect(t.offerValue, 0);
  });

  test('outside the validity dates: no offer', () {
    final jan = DateTime(2027, 1, 2, 12);
    expect(termsFor(cashback(), buy(20000, croma, at: jan)).offerValue, 0);
  });

  Terms debit(Purchase p) => score(
    Method.account(otherbankSavings, MethodKind.debitCard),
    p,
    const Wallet(accounts: [otherbankSavings]),
    const TrackerState(),
    cat,
    p.at,
  );

  test('weekend debit offer: ₹120 off on Saturday', () {
    final sat = DateTime(2026, 12, 12, 13);
    expect(
      debit(buy(600, swiggy, channel: PayChannel.online, at: sat)).offerValue,
      rupees(120),
    );
  });

  test('weekend debit offer: nothing on Friday, nothing under ₹500', () {
    final sat = DateTime(2026, 12, 12, 13);
    expect(debit(buy(600, swiggy, channel: PayChannel.online)).offerValue, 0);
    expect(
      debit(buy(400, swiggy, channel: PayChannel.online, at: sat)).offerValue,
      0,
    );
  });

  test('bank names match however they are written', () {
    expect(bankKey('HDFC Bank'), bankKey('hdfc'));
    expect(bankKey('HDFC Bank Ltd.'), 'hdfc');
    expect(bankKey('SBI Card'), 'sbi');
    expect(bankKey('Axis Bank'), isNot(bankKey('ICICI Bank')));
    // The weekend debit offer is from "Otherbank"; an account typed as
    // "OtherBank Ltd" still gets it.
    const typed = BankAccount(id: 't', bank: 'OtherBank Ltd', label: 'Savings');
    final sat = DateTime(2026, 12, 12, 13);
    final t = score(
      Method.account(typed, MethodKind.debitCard),
      buy(600, swiggy, channel: PayChannel.online, at: sat),
      const Wallet(accounts: [typed]),
      const TrackerState(),
      cat,
      sat,
    );
    expect(t.offerValue, rupees(120));
  });

  test('an offer can leave out one card of the bank', () {
    final c = catalogue((j) {
      final o = (j['offers'] as List)[0] as Map<String, dynamic>;
      o['eligible'] = {
        'instrument': 'credit',
        'excluded_card_ids': ['testbank-cashback'],
      };
    });
    expect(termsFor(cashback(), buy(20000, croma), c: c).offerValue, 0);
  });
}
