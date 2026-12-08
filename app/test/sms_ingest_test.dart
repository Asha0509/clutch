import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/entry.dart';
import 'package:clutch/data/platform/sms.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();
final _now = DateTime(2026, 12, 11, 19, 40);

class _Inbox extends SmsSource {
  _Inbox(this.msgs);
  final List<RawSms> msgs;

  @override
  Future<SmsAccess> status() async => SmsAccess.granted;

  @override
  Future<List<RawSms>> inbox(DateTime since) async =>
      msgs.where((m) => !m.at.isBefore(since)).toList();
}

class _PdfEntry extends AppEntry {
  const _PdfEntry(this.text);
  final String text;

  @override
  Future<String?> pickPdf() async => '/tmp/fake_statement.pdf';

  @override
  Future<String> pdfText(String path, {String? password}) async => text;

  @override
  Future<void> deletePdf(String path) async {}
}

/// Files by path: (password or null, text).
class _Files extends AppEntry {
  _Files(this.files);
  final Map<String, (String?, String)> files;
  final deleted = <String>[];

  @override
  Future<List<String>> pickPdfs() async => files.keys.toList();

  @override
  Future<String> pdfText(String path, {String? password}) async {
    final (lock, text) = files[path]!;
    if (lock != null && lock != password) {
      throw const FormatException('password');
    }
    return text == 'bad' ? throw StateError('bad') : text;
  }

  @override
  Future<void> deletePdf(String path) async => deleted.add(path);
}

RawSms _sms(String body, DateTime at, [String from = 'VM-TSTBNK-S']) =>
    RawSms(from, body, at);

void main() {
  late ClutchDb db;
  late RealClutchRepository repo;
  late _Inbox inbox;

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    inbox = _Inbox([]);
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
    );
    await repo.saveCard(
      const UserCard(
        id: 'cb',
        catalogueCardId: 'testbank-cashback',
        bank: 'Testbank',
        name: 'Cashback',
        last4: '1111',
        network: CardNetwork.visa,
        billingDay: 10,
        dueDay: 30,
        anniversaryMonth: 3,
      ),
    );
    await repo.saveAccount(
      const BankAccount(
        id: 'sav',
        bank: 'Testbank',
        label: 'Savings',
        accountLast4: '4321',
        debitLast4: '8888',
      ),
    );
  });
  tearDown(() => db.close());

  test('history import: spends, UPI, statement, payment; no repeats, no OTPs', () async {
    final spend = _sms(
      'Rs.2,400.00 spent on your credit card XX1111 at AMAZON PAY INDIA PVT on 05-12-26.',
      DateTime(2026, 12, 5, 13),
    );
    inbox.msgs.addAll([
      spend,
      spend, // same SMS twice: counted once
      _sms(
        'Your A/c XX4321 is debited for Rs 120.00 on 06-12-2026 to VPA chaiwala@okaxis UPI Ref No 633512345678.',
        DateTime(2026, 12, 6, 9),
      ),
      _sms(
        'Statement for card XX1111: Total amount due Rs.18,450.75, Minimum due Rs.920.00. Pay by 28-12-2026.',
        DateTime(2026, 12, 8, 8),
      ),
      _sms(
        '482913 is the OTP for your transaction of Rs.2,000. Do not share it.',
        DateTime(2026, 12, 9),
      ),
      _sms('Your txn of Rs.500 is pending.', DateTime(2026, 12, 9, 1)),
      _sms('Lunch at 1? Rs 200 each', DateTime(2026, 12, 9), '+919800000000'),
    ]);

    final last = await repo.importSmsHistory().last;
    expect((last.transactions, last.cards, last.done), (2, 2, true));

    final txns = await repo.watchTransactions(const TransactionQuery()).first;
    final amazon = txns.firstWhere((t) => t.methodId == 'cb');
    // Merchant table match → Amazon, a 5% partner on this card: ₹120.
    expect((amazon.merchant, amazon.rewardsPaise), ('Amazon', rupees(120)));
    expect(amazon.rawMerchant, 'AMAZON PAY INDIA PVT');
    final upi = txns.firstWhere((t) => t.methodId == 'sav:upi');
    expect((upi.merchant, upi.refNo), ('Chaiwala', '633512345678'));

    // The statement teaches the cycle: billed on the 8th, due on the 28th.
    final card = (await repo.watchCards().first).single;
    expect((card.billingDay, card.dueDay), (8, 28));

    // Only the money message nobody could read is kept, redacted.
    expect(
      await repo.unparsedSmsReport(),
      'TSTBNK | Your txn of Rs.XXX is pending.',
    );

    // Payment received marks the statement paid.
    inbox.msgs.add(
      _sms(
        'Payment of Rs.18,450.75 received towards your credit card XX1111. Thank you.',
        DateTime(2026, 12, 11, 10),
      ),
    );
    expect(await repo.syncSms(), 0);
    final d = await repo.watchCardDetail('cb').first;
    expect(d.statements.single.paidOn, DateTime(2026, 12, 11, 10));
  });

  test(
    'a payment Clutch started is confirmed by its SMS, not doubled',
    () async {
      await repo.addTransaction(
        Transaction(
          id: 'clutch-1',
          at: DateTime(2026, 12, 11, 19, 30),
          amountPaise: rupees(560),
          merchant: 'Swiggy',
          category: SpendCategory.dining,
          methodId: 'cb',
          source: TxnSource.clutch,
        ),
      );
      await repo.importSmsHistory().last; // sets the sync point
      inbox.msgs.add(
        _sms(
          'INR 560.00 was spent on card ending 1111 at PAYU*SWIGGY. Ref no 99887766.',
          DateTime(2026, 12, 11, 19, 33),
        ),
      );
      expect(await repo.syncSms(), 0);
      final t =
          (await repo.watchTransactions(const TransactionQuery()).first).single;
      expect((t.id, t.last4, t.refNo), ('clutch-1', '1111', '99887766'));
    },
  );

  Purchase swiggy(DateTime at) => Purchase(
    merchant: const Merchant(
      name: 'Swiggy',
      category: SpendCategory.dining,
      confidence: 0.95,
    ),
    amountPaise: rupees(560),
    channel: PayChannel.upiQr,
    at: at,
  );

  test('Pay tap → SMS confirms under the card the bank names', () async {
    await repo.importSmsHistory().last;
    final confirmed = repo.watchConfirmations().first;
    await repo.startPayment(swiggy(_now), suggestedMethodId: 'cb');
    inbox.msgs.add(
      _sms(
        'INR 560.00 was spent on card ending 1111 at PAYU*SWIGGY.',
        _now.add(const Duration(minutes: 2)),
      ),
    );
    await repo.syncSms();
    final c = await confirmed;
    expect(
      (c.merchant, c.methodLabel, c.followedSuggestion),
      ('Swiggy', 'Testbank Cashback ••1111', true),
    );
    final t =
        (await repo.watchTransactions(const TransactionQuery()).first).single;
    expect((t.source, t.last4, t.methodId), (TxnSource.clutch, '1111', 'cb'));
    expect(await repo.watchPendingPayments().first, isEmpty);
  });

  test('no SMS in 10 min → "Did you pay?"; Yes records it once', () async {
    await repo.startPayment(
      swiggy(_now.subtract(const Duration(minutes: 11))),
      suggestedMethodId: 'cb',
    );
    // startPayment stamps the clock, so move the pending row back 11 minutes.
    await db
        .update(db.pendingPayments)
        .write(
          PendingPaymentsCompanion(
            startedAt: Value(_now.subtract(const Duration(minutes: 11))),
          ),
        );
    final due = await repo.watchPendingPayments().first;
    expect(due.single.purchase.merchant.name, 'Swiggy');
    expect((await repo.takeOverduePayments()).length, 1);
    expect(await repo.takeOverduePayments(), isEmpty); // notified once
    await repo.resolvePendingPayment(due.single.id, paid: true);
    expect(
      (await repo.watchTransactions(const TransactionQuery()).first).length,
      1,
    );
    expect(await repo.watchPendingPayments().first, isEmpty);
  });

  test('statements read before the card is added are not lost', () async {
    const from = 'VM-HDFCBK-S';
    inbox.msgs.addAll([
      _sms(
        'Rs.2,400.00 spent on your credit card XX2222 at AMAZON on 05-12-26.',
        DateTime(2026, 11, 5, 13),
        from,
      ),
      _sms(
        'Statement for card XX2222: Total amount due Rs.2,400.00, Minimum due Rs.120.00. Pay by 28-11-2026.',
        DateTime(2026, 11, 8, 8),
        from,
      ),
      _sms(
        'Payment of Rs.2,400.00 received towards your credit card XX2222. Thank you.',
        DateTime(2026, 11, 20, 10),
        from,
      ),
      _sms(
        'Statement for card XX2222: Total amount due Rs.900.00, Minimum due Rs.45.00. Pay by 29-12-2026.',
        DateTime(2026, 12, 9, 8),
        from,
      ),
    ]);
    await repo.importSmsHistory().last;
    final found = (await repo.watchDetectedMethods().first).single;
    expect((found.billingDay, found.dueDay), (9, 29));

    await repo.saveCard(
      const UserCard(
        id: 'new',
        catalogueCardId: 'testbank-cashback',
        bank: 'HDFC Bank',
        name: 'Cashback',
        last4: '2222',
        network: CardNetwork.visa,
        billingDay: 1,
        dueDay: 20,
        anniversaryMonth: 1,
      ),
    );
    final card = (await repo.watchCards().first).firstWhere(
      (c) => c.id == 'new',
    );
    expect((card.billingDay, card.dueDay), (9, 29));
    final st = (await repo.watchCardDetail('new').first).statements;
    expect(st.map((s) => s.totalDuePaise), [rupees(900), rupees(2400)]);
    expect(st.last.paidOn, DateTime(2026, 11, 20, 10));
    expect(st.first.paidOn, isNull);
  });

  test('a card found in SMS moves to the wallet when added', () async {
    inbox.msgs.add(
      _sms(
        'Rs.2,400.00 spent on your credit card XX2222 at AMAZON on 05-12-26.',
        DateTime(2026, 12, 5, 13),
        'VM-HDFCBK-S',
      ),
    );
    await repo.importSmsHistory().last;
    final found = (await repo.watchDetectedMethods().first).single;
    expect(
      (found.bank, found.last4, found.kind, found.transactionCount),
      ('HDFC Bank', '2222', DetectedKind.card, 1),
    );
    var t =
        (await repo.watchTransactions(const TransactionQuery()).first).single;
    expect(t.methodLabel, 'HDFC Bank card ••2222 (not added)');

    await repo.saveCard(
      const UserCard(
        id: 'new',
        catalogueCardId: 'testbank-cashback',
        bank: 'Testbank',
        name: 'Cashback',
        last4: '2222',
        network: CardNetwork.visa,
        billingDay: 1,
        dueDay: 20,
        anniversaryMonth: 1,
      ),
    );
    t = (await repo.watchTransactions(const TransactionQuery()).first).single;
    expect((t.methodId, t.rewardsPaise), ('new', rupees(120)));
    expect(await repo.watchDetectedMethods().first, isEmpty);
  });

  test('money left on the table: Amazon on UPI vs the 5% card', () async {
    await repo.addTransaction(
      Transaction(
        id: 'a',
        at: DateTime(2026, 12, 5),
        amountPaise: rupees(2400),
        merchant: 'Amazon',
        category: SpendCategory.electronics,
        methodId: 'sav:upi',
        source: TxnSource.sms,
      ),
    );
    final r = await repo
        .watchMissedSavings(DateTime(2026, 12), DateTime(2027))
        .first;
    expect(r.transactionsChecked, 1);
    expect(r.items.single.bestMethodLabel, contains('Cashback'));
    expect(r.missedPaise, greaterThanOrEqualTo(rupees(100)));
  });

  test(
    'SMS matches by (bank, last4) when two banks share the same last4',
    () async {
      await repo.saveCard(
        const UserCard(
          id: 'hdfc-1111',
          catalogueCardId: 'otherbank-flat',
          bank: 'HDFC Bank',
          name: 'Millennia',
          last4: '1111',
          network: CardNetwork.visa,
          billingDay: 15,
          dueDay: 5,
          anniversaryMonth: 1,
        ),
      );
      inbox.msgs.add(
        _sms(
          'Rs.1,200.00 spent on your credit card XX1111 at AMAZON on 05-12-26.',
          DateTime(2026, 12, 5, 14),
          'VM-HDFCBK-S',
        ),
      );
      await repo.importSmsHistory().last;
      final t =
          (await repo.watchTransactions(const TransactionQuery()).first).single;
      expect(t.methodId, 'hdfc-1111');
    },
  );

  test(
    'several statements: each into its card, questions only when needed',
    () async {
      String pdf(String last4, String line) =>
          '''
Card No: 4321 XXXX XXXX $last4
Statement Date : 10/12/2026
Payment Due Date : 30/12/2026
Total Amount Due : Rs. 500.00
$line
''';
      const swiggy = '05/12/2026  SWIGGY BANGALORE  250.00';
      final files = _Files({
        'a': (null, pdf('1111', swiggy)),
        'b': (null, pdf('1111', swiggy)), // the same one picked twice
        'c': ('pw', pdf('1111', '06/12/2026  AMAZON  300.00')),
        'd': ('pw', pdf('9999', '07/12/2026  AMAZON  400.00')),
        'e': (null, 'bad'),
      });
      final r = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        sms: inbox,
        entry: files,
      );
      List<StatementProblem?> problems(List<StatementImport> b) => [
        for (final x in b) x.problem,
      ];

      var batch = await r.pickStatements();
      expect(problems(batch), [
        null,
        null,
        StatementProblem.password,
        StatementProblem.password,
        StatementProblem.unreadable,
      ]);
      expect([batch[0].added, batch[1].added], [1, 0]);
      final card = batch[0].cardId!;

      batch = await r.answerStatement(batch[2].id, password: 'no');
      expect(batch[2].problem, StatementProblem.password);
      // One right password opens both files; the second is for an unknown card.
      batch = await r.answerStatement(batch[2].id, password: 'pw');
      expect(problems(batch).sublist(2, 4), [null, StatementProblem.whichCard]);
      batch = await r.answerStatement(batch[3].id, cardId: card);
      expect(batch[3].problem, isNull);
      expect(batch[3].added, 1);

      final all = await r.watchTransactions(const TransactionQuery()).first;
      expect(
        all.map((t) => t.amountPaise),
        unorderedEquals([rupees(250), rupees(300), rupees(400)]),
      );
      await r.closeStatements();
      expect(files.deleted.toSet(), files.files.keys.toSet());
    },
  );

  test('only the card\'s own bank can move its dates', () async {
    Future<int> dueAfter(String from, DateTime at) async {
      inbox.msgs.add(
        _sms(
          'Card ending 1234. Total due Rs 500. Due date 28-12-2026',
          at,
          from,
        ),
      );
      await repo.importSmsHistory().last;
      return (await repo.watchCards().first)
          .singleWhere((c) => c.id == 'hd')
          .dueDay;
    }

    await repo.saveCard(
      const UserCard(
        id: 'hd',
        catalogueCardId: 'testbank-cashback',
        bank: 'HDFC Bank',
        name: 'Card',
        last4: '1234',
        network: CardNetwork.visa,
        billingDay: 15,
        dueDay: 5,
        anniversaryMonth: 3,
      ),
    );
    expect(await dueAfter('VM-CITIZN', DateTime(2026, 12, 8)), 5);
    expect(await dueAfter('VM-RBLXYZ', DateTime(2026, 12, 8, 1)), 5);
    expect(await dueAfter('VM-HDFCBN', DateTime(2026, 12, 8, 2)), 28);
  });

  test('a lookalike sender lists a payment but never confirms one', () async {
    const shop = Merchant(name: 'Shop', category: SpendCategory.other);
    await repo.startPayment(
      Purchase(
        merchant: shop,
        amountPaise: rupees(777),
        channel: PayChannel.upiQr,
        at: _now,
      ),
      suggestedMethodId: 'cb',
    );
    RawSms paid(String from) => _sms(
      'Rs.777.00 spent on your credit card XX1111 at SHOP on 11-12-26.',
      _now,
      from,
    );
    Future<int> pending() async =>
        (await db.select(db.pendingPayments).get()).length;
    inbox.msgs.add(paid('VM-RBLXYZ'));
    await repo.importSmsHistory().last;
    expect(await pending(), 1);
    inbox.msgs.add(paid('VM-TSTBNK'));
    await repo.importSmsHistory().last;
    expect(await pending(), 0);
  });

  test('deleting everything stops an SMS read that is still running', () async {
    for (var i = 1; i <= 60; i++) {
      inbox.msgs.add(
        _sms(
          'Rs.$i.00 spent on your credit card XX1111 at SHOP on 05-12-26.',
          DateTime(2026, 12, 5, 13, i % 60),
        ),
      );
    }
    var first = true;
    await for (final _ in repo.importSmsHistory()) {
      if (first) await repo.deleteAllData();
      first = false;
    }
    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.smsSeen).get(), isEmpty);
    expect(await db.select(db.settings).get(), isEmpty);
  });

  test('an SMS between scan and Pay keeps the shop\'s order number', () async {
    final m = await repo.resolveScan('upi://pay?pa=shop@ybl&pn=Shop&tr=B42');
    inbox.msgs.add(
      _sms(
        'Rs.99.00 spent on your credit card XX1111 at SOME SMALL SHOP on 05-12-26.',
        DateTime(2026, 12, 5, 13),
      ),
    );
    await repo.importSmsHistory().last;
    final u = repo.payUri(m, null);
    expect(u.queryParameters['tr'], 'B42');
  });

  test('a shared PDF is read; closing early stops and deletes', () async {
    const text = '''
Card No: 4321 XXXX XXXX 1111
Statement Date : 10/12/2026
Payment Due Date : 30/12/2026
Total Amount Due : Rs. 500.00
05/12/2026  SWIGGY BANGALORE  250.00
''';
    final files = _Files({
      'x': (null, text),
      'y': ('pw', text),
      'shared': (null, text),
    });
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      entry: files,
    );
    final reading = r.pickStatements();
    await Future<void>.delayed(Duration.zero);
    await r.closeStatements();
    await reading; // doesn't throw
    expect(files.deleted.toSet(), {'x', 'y', 'shared'});
    files.deleted.clear();

    files.files['shared'] = (null, text.replaceAll('250.00', '260.00'));
    r.sharedStatementPath = 'shared';
    // Another app may have sent it: nothing is saved before the user answers.
    final asked = (await r.pickStatements()).single;
    expect(asked.problem, StatementProblem.whichCard);
    expect(
      (await r.watchTransactions(const TransactionQuery()).first).map(
        (t) => t.amountPaise,
      ),
      isNot(contains(rupees(260))),
    );
    final card = (await r.watchCards().first).firstWhere(
      (c) => c.last4 == '1111',
    );
    final saved = await r.answerStatement(asked.id, cardId: card.id);
    expect(saved.single.added, 1);
    expect(files.deleted, contains('shared'));
    expect(r.sharedStatementPath, isNull);
  });

  test(
    'PDF statement import preserves repeat same-day spends and imports refunds',
    () async {
      const statementText = '''
Credit Card Statement
Card No: 4321 XXXX XXXX 1111
Statement Date : 10/12/2026
Payment Due Date : 30/12/2026
Total Amount Due : Rs. 500.00
Minimum Amount Due : Rs. 100.00

Domestic Transactions
05/12/2026  SWIGGY BANGALORE                 250.00
05/12/2026  SWIGGY BANGALORE                 250.00
06/12/2026  AMAZON REFUND                    150.00 Cr
07/12/2026  PAYMENT RECEIVED - THANK YOU     500.00 Cr
''';
      final pdfRepo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        sms: inbox,
        entry: const _PdfEntry(statementText),
      );
      final added = await pdfRepo.pickAndImportStatement();
      expect(added, 3);

      final txns = await pdfRepo
          .watchTransactions(const TransactionQuery())
          .first;
      expect(
        txns.where((t) => t.direction == TxnDirection.spend),
        hasLength(2),
      );
      final refund = txns.singleWhere(
        (t) => t.direction == TxnDirection.refund,
      );
      expect(refund.amountPaise, rupees(150));
      expect(refund.source, TxnSource.statement);
    },
  );

  test(
    'imported statement PDFs feed accuracy; an older one never rolls back',
    () async {
      await repo.saveCard(
        const UserCard(
          id: 'rp',
          catalogueCardId: 'testbank-rupay-points',
          bank: 'Testbank',
          name: 'RuPay Points',
          last4: '2222',
          network: CardNetwork.rupay,
          billingDay: 18,
          dueDay: 8,
          anniversaryMonth: 1,
        ),
      );
      String pdf(String date, String due, int closing, String lines) =>
          '''
Card No: 4321 XXXX XXXX 2222
Statement Date : $date
Payment Due Date : $due
Total Amount Due : Rs. 1,500.00
Reward Points Summary  Opening Balance 900  Earned 100  Closing Balance $closing
$lines
''';
      Future<void> import(String text) => RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        sms: inbox,
        entry: _PdfEntry(text),
      ).pickAndImportStatement();

      // Newest first, the order people usually find them in.
      await import(
        pdf(
          '18/11/2026',
          '08/12/2026',
          1100,
          '01/11/2026  SWIGGY BANGALORE  1,500.00',
        ),
      );
      await import(pdf('17/10/2026', '06/11/2026', 1000, ''));

      final a = (await repo.pointsAccuracy()).single;
      expect(a.cardId, 'rp');
      expect((a.predictedPoints, a.statementPoints), (100, 100));

      final card = (await repo.watchCards().first).singleWhere(
        (c) => c.id == 'rp',
      );
      expect(card.pointsBalance, 1100);
      expect((card.billingDay, card.dueDay), (18, 8));
    },
  );
}
