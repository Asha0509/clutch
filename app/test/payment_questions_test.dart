// Doubtful payments are asked about, not decided. Answers about a payee are
// remembered (tagging the way Fold does). Refunds link to their purchase.
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/entry.dart';
import 'package:clutch/data/platform/sms.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();
final _now = DateTime(2026, 12, 11, 19, 40);

class _Inbox extends SmsSource {
  final msgs = <RawSms>[];
  @override
  Future<SmsAccess> status() async => SmsAccess.granted;
  @override
  Future<List<RawSms>> inbox(DateTime since) async =>
      msgs.where((m) => !m.at.isBefore(since)).toList();
}

class _Pdf extends AppEntry {
  String text = '';
  @override
  Future<List<String>> pickPdfs() async => ['s'];
  @override
  Future<String> pdfText(String path, {String? password}) async => text;
  @override
  Future<void> deletePdf(String path) async {}
}

const _hdfc = UserCard(
  id: 'hd',
  catalogueCardId: 'otherbank-flat',
  bank: 'HDFC Bank',
  name: 'HDFC',
  last4: '1111',
  network: CardNetwork.visa,
  billingDay: 3,
  dueDay: 23,
  anniversaryMonth: 3,
);

void main() {
  late ClutchDb db;
  late _Inbox inbox;
  late _Pdf pdf;
  late RealClutchRepository repo;

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    inbox = _Inbox();
    pdf = _Pdf();
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      entry: pdf,
    );
  });
  tearDown(() => db.close());

  DateTime day(int d) => DateTime(2026, 12, d, 10);
  String upi(int rupees, String to, int d) =>
      'Sent Rs.$rupees.00 from Kotak Bank AC X5678 to $to on $d-12-26.UPI Ref 6345123456$d.';
  Future<List<PaymentQuestion>> questions() =>
      repo.watchPaymentQuestions().first;
  Future<List<Transaction>> payments() => repo
      .watchTransactions(const TransactionQuery(includeExcluded: true))
      .first;

  test(
    'an unknown payee is asked once, and the answer is remembered',
    () async {
      inbox.msgs
        ..add(RawSms('VM-KOTAKB-S', upi(500, 'ravi.k@okaxis', 1), day(1)))
        ..add(RawSms('VM-KOTAKB-S', upi(700, 'ravi.k@okaxis', 2), day(2)));
      await repo.importSmsHistory().last;
      final q = (await questions()).single;
      expect(q.kind, PaymentQuestionKind.whatIsPayee);
      expect(q.transactionIds, hasLength(2));
      expect(q.text, contains('2 payments'));
      expect(
        q.choices.map((c) => c.id),
        containsAll(['self', 'family', 'cat:grocery']),
      );
      expect((await payments()).every((t) => t.needsCheck), isTrue);

      await repo.answerPaymentQuestion(q.id, 'self');
      expect(await questions(), isEmpty);
      expect(
        (await payments()).every((t) => t.excluded && !t.needsCheck),
        isTrue,
      );

      // The next payment to Ravi follows the answer without asking.
      inbox.msgs.add(
        RawSms('VM-KOTAKB-S', upi(900, 'ravi.k@okaxis', 11), _now),
      );
      await repo.syncSms();
      expect(await questions(), isEmpty);
      expect(
        (await payments()).firstWhere((t) => t.amountPaise == 90000).excluded,
        isTrue,
      );
    },
  );

  test('a one-off unknown payee is not asked about', () async {
    inbox.msgs.add(RawSms('VM-KOTAKB-S', upi(250, 'someone@ybl', 1), day(1)));
    await repo.importSmsHistory().last;
    expect(await questions(), isEmpty);
    expect((await payments()).single.needsCheck, isFalse);
  });

  test('a category answer teaches the payee', () async {
    inbox.msgs
      ..add(RawSms('VM-KOTAKB-S', upi(250, 'laxmikirana@ybl', 1), day(1)))
      ..add(RawSms('VM-KOTAKB-S', upi(180, 'laxmikirana@ybl', 3), day(3)));
    await repo.importSmsHistory().last;
    await repo.answerPaymentQuestion(
      (await questions()).single.id,
      'cat:grocery',
    );
    inbox.msgs.add(
      RawSms('VM-KOTAKB-S', upi(300, 'laxmikirana@ybl', 11), _now),
    );
    await repo.syncSms();
    expect(await questions(), isEmpty);
    expect((await payments()).map((t) => t.category).toSet(), {
      SpendCategory.grocery,
    });
  });

  test('a card bill matched only by amount is asked about', () async {
    await repo.saveCard(_hdfc);
    inbox.msgs
      ..add(
        RawSms(
          'VM-HDFCBK-S',
          'Payment of INR 20000 credited to your HDFC Bank Credit Card XX1111 on 09-12-26. Thank you',
          day(9),
        ),
      )
      ..add(RawSms('VM-KOTAKB-S', upi(20000, 'someone@okaxis', 9), day(9)));
    await repo.importSmsHistory().last;
    final q = (await questions()).single;
    expect(q.kind, PaymentQuestionKind.cardBill);
    expect((await payments()).single.excluded, isTrue); // most likely: the bill
    await repo.answerPaymentQuestion(q.id, 'no');
    expect((await payments()).single.excluded, isFalse);
  });

  test(
    'a card statement credit that says neither refund nor payment',
    () async {
      await repo.saveCard(_hdfc);
      pdf.text = [
        'Card No: 4321 XXXX XXXX 1111',
        '05/12/2026  SWIGGY BANGALORE  500.00',
        '06/12/2026  ADJUSTMENT 9912  150.00 Cr',
      ].join('\n');
      await repo.pickStatements();
      final q = (await questions()).singleWhere(
        (q) => q.kind == PaymentQuestionKind.refundOrNot,
      );
      expect(q.choices.map((c) => c.id), ['refund', 'bill']);
      final credit = (await payments()).firstWhere(
        (t) => t.amountPaise == 15000,
      );
      expect(credit.excluded, isTrue); // not counted until answered
      await repo.answerPaymentQuestion(q.id, 'refund');
      expect(
        (await payments()).firstWhere((t) => t.amountPaise == 15000).excluded,
        isFalse,
      );
    },
  );

  test('a refund links to its purchase, or asks which one', () async {
    await repo.saveCard(_hdfc);
    inbox.msgs
      ..add(
        RawSms(
          'VM-HDFCBK-S',
          'Rs.800.00 spent on HDFC Bank Card XX1111 at AMAZON on 02-11-26.',
          DateTime(2026, 11, 2, 10),
        ),
      )
      ..add(
        RawSms(
          'VM-HDFCBK-S',
          'Rs.500.00 spent on HDFC Bank Card XX1111 at AMAZON on 03-11-26.',
          DateTime(2026, 11, 3, 10),
        ),
      )
      ..add(
        RawSms(
          'VM-HDFCBK-S',
          'Rs.400.00 refund credited to your HDFC Bank Card XX1111 from AMAZON on 05-12-26',
          day(5),
        ),
      );
    await repo.importSmsHistory().last;
    final q = (await questions()).singleWhere(
      (q) => q.kind == PaymentQuestionKind.refundFor,
    );
    expect(q.choices, hasLength(3)); // two purchases + none
    final nov2 = (await payments()).firstWhere((t) => t.amountPaise == 80000);
    await repo.answerPaymentQuestion(q.id, nov2.id);
    final refund = (await payments()).firstWhere(
      (t) => t.direction == TxnDirection.refund,
    );
    expect(refund.refundOfId, nov2.id);
    // The refund counts in November, not December.
    final dec = await repo
        .watchSpends(DateTime(2026, 12), DateTime(2027))
        .first;
    expect(dec.refundsPaise, 0);
    final nov = await repo
        .watchSpends(DateTime(2026, 11), DateTime(2026, 12))
        .first;
    expect(nov.totalPaise, 80000 + 50000 - 40000);
  });

  test('a statement row the balance can\'t settle: money in or out?', () async {
    await repo.saveAccount(
      const BankAccount(
        id: 'k',
        bank: 'Kotak',
        label: 'Kotak 811',
        accountLast4: '5678',
      ),
    );
    pdf.text = File(
      '../packages/clutch_engine/test/fixtures/account_statement_kotak.txt',
    ).readAsStringSync();
    await repo.pickStatements();
    final q = (await questions()).singleWhere(
      (q) => q.kind == PaymentQuestionKind.moneyInOrOut,
    );
    expect(q.text, contains('₹50'));
    await repo.answerPaymentQuestion(q.id, 'in');
    expect((await payments()).any((t) => t.amountPaise == 5000), isFalse);
  });

  test(
    'credit limit in use: typed limit + SMS available limit → alert',
    () async {
      await repo.saveCard(_hdfc);
      await repo.setCreditLimit('hd', rupees(100000));
      inbox.msgs.add(
        RawSms(
          'VM-HDFCBK-S',
          'Rs.1,250.00 spent on HDFC Bank Card XX1111 at AMAZON on 09-12-26. Avl Lmt: Rs 55,000.00',
          day(9),
        ),
      );
      await repo.importSmsHistory().last;
      final a = (await repo.watchAlerts().first).where(
        (a) => a.id.startsWith('limit-'),
      );
      expect(a.single.title, 'HDFC Bank HDFC: 45% of the limit in use');
      await repo.removeCard('hd');
      expect(await repo.creditLimit('hd'), isNull);
    },
  );

  test('a statement gives the credit limit', () async {
    await repo.saveCard(_hdfc);
    pdf.text = [
      'Card No: 4321 XXXX XXXX 1111',
      'Statement Date: 03/12/2026',
      'Payment Due Date: 23/12/2026',
      'Total Amount Due: 40,000.00',
      'Credit Limit: 1,00,000.00',
      '05/11/2026  SWIGGY BANGALORE  500.00',
    ].join('\n');
    await repo.pickStatements();
    expect(await repo.creditLimit('hd'), rupees(100000));
    expect(
      (await repo.watchAlerts().first).any((a) => a.id == 'limit-hd-2026-12'),
      isTrue,
    );
  });

  test('Kotak League statement: bill payment not asked about, 4 purchases', () async {
    await repo.saveCard(_hdfc); // last 4 = 1111, as in the fixture
    pdf.text = File(
      '../packages/clutch_engine/test/fixtures/card_statement_kotak_league.txt',
    ).readAsStringSync();
    final r = (await repo.pickStatements()).single;
    expect(r.problem, isNull);
    expect(r.added, 4);
    expect(
      (await questions()).where(
        (q) => q.kind == PaymentQuestionKind.refundOrNot,
      ),
      isEmpty,
    );
    expect(await repo.creditLimit('hd'), rupees(100000));
  });
}
