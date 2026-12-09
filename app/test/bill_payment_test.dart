// Paying a card bill from a bank account is a transfer between the user's
// own accounts: not spending, and not a refund on the card.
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
const _axis = UserCard(
  id: 'ax',
  catalogueCardId: 'otherbank-flat',
  bank: 'Axis Bank',
  name: 'Axis',
  last4: '1111',
  network: CardNetwork.visa,
  billingDay: 3,
  dueDay: 23,
  anniversaryMonth: 3,
);

class _Inbox extends SmsSource {
  final msgs = <RawSms>[];
  @override
  Future<SmsAccess> status() async => SmsAccess.granted;
  @override
  Future<List<RawSms>> inbox(DateTime since) async =>
      msgs.where((m) => !m.at.isBefore(since)).toList();
}

class _Pdf extends AppEntry {
  _Pdf(this.text);
  final String text;
  @override
  Future<List<String>> pickPdfs() async => ['s'];
  @override
  Future<String> pdfText(String path, {String? password}) async => text;
  @override
  Future<void> deletePdf(String path) async {}
}

void main() {
  late ClutchDb db;
  late _Inbox inbox;
  late RealClutchRepository repo;
  final d1 = _now.subtract(const Duration(days: 2));
  final d2 = _now.subtract(const Duration(days: 1));
  const debit =
      'Sent Rs.20,000.00 from Kotak Bank AC X5678 to someone@okaxis on 09-12-26.UPI Ref 634512345678.';
  const cardCredit =
      'Payment of INR 20000 credited to your Axis Bank Credit Card XX1111 on 09-12-26. Thank you';

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    inbox = _Inbox();
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
    );
  });
  tearDown(() => db.close());

  Future<List<Transaction>> spends() async => [
    for (final t
        in await repo.watchTransactions(const TransactionQuery()).first)
      if (!t.excluded) t,
  ];

  test('sync runs the history import when setup never finished it', () async {
    inbox.msgs.add(RawSms('VM-KOTAKB-S', debit, d1));
    expect(await repo.syncSms(), 1);
  });

  test('a debit to CRED or a card bill is not spending', () async {
    inbox.msgs.add(
      RawSms(
        'VM-KOTAKB-S',
        'Sent Rs.5,000.00 from Kotak Bank AC X5678 to CRED Club on 09-12-26.UPI Ref 634512345679.',
        d1,
      ),
    );
    await repo.importSmsHistory().last;
    expect(await spends(), isEmpty);
  });

  test('the card credit first, then the bank debit', () async {
    inbox.msgs
      ..add(RawSms('VM-AXISBK-S', cardCredit, d1))
      ..add(RawSms('VM-KOTAKB-S', debit, d2));
    await repo.saveCard(_axis);
    await repo.importSmsHistory().last;
    expect(await spends(), isEmpty);
  });

  test('the bank debit first, then the card credit', () async {
    inbox.msgs
      ..add(RawSms('VM-KOTAKB-S', debit, d1))
      ..add(RawSms('VM-AXISBK-S', cardCredit, d2));
    await repo.saveCard(_axis);
    await repo.importSmsHistory().last;
    expect(await spends(), isEmpty);
  });

  test('a debit of another amount still counts', () async {
    inbox.msgs
      ..add(RawSms('VM-KOTAKB-S', debit, d1))
      ..add(RawSms('VM-AXISBK-S', cardCredit.replaceAll('20000', '19000'), d2));
    await repo.importSmsHistory().last;
    expect((await spends()).single.amountPaise, 2000000);
  });

  test('a card statement: the bill payment credit is no refund, the bank debit no spend', () async {
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      entry: _Pdf(
        [
          'Card No: 4321 XXXX XXXX 1111',
          'Statement Date : 10/12/2026',
          'Payment Due Date : 30/12/2026',
          'Total Amount Due : Rs. 500.00',
          '05/12/2026  SWIGGY BANGALORE  500.00',
          '09/12/2026  UPI PAYMENT RECEIVED  20,000.00 Cr',
          '09/12/2026  AMAZON REFUND  150.00 Cr',
        ].join('\n'),
      ),
    );
    await r.saveCard(_axis);
    inbox.msgs.add(RawSms('VM-KOTAKB-S', debit, d1));
    await r.importSmsHistory().last;
    expect((await r.pickStatements()).single.added, 2); // Swiggy + refund
    final all = await r.watchTransactions(const TransactionQuery()).first;
    expect(
      [
        for (final t in all)
          if (t.direction != TxnDirection.spend) t.amountPaise,
      ],
      [15000],
    );
    expect(all.firstWhere((t) => t.amountPaise == 2000000).excluded, isTrue);
  });
}
