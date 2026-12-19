import 'dart:convert';
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/background.dart';
import 'package:clutch/data/platform/entry.dart';
import 'package:clutch/data/platform/gmail.dart';
import 'package:clutch/data/platform/notifications.dart';
import 'package:clutch/data/platform/sms.dart';
import 'package:clutch/data/real_repository.dart';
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

class _Gmail extends GmailSource {
  final mail = <RawSms>[];
  bool lost = false;
  final revoked = <String>[];
  var pdfs = <String>[];
  @override
  Future<List<String>> statementPdfs(String token, {int max = 24}) async {
    if (lost) throw GmailAccessLost();
    return pdfs;
  }

  @override
  Future<String?> token({required bool interactive}) async => 'pass';
  @override
  Future<void> revoke(String token) async => revoked.add(token);
  @override
  Future<List<RawSms>> bankMail(
    String token, {
    DateTime? since,
    int max = 400,
  }) async {
    if (lost) throw GmailAccessLost();
    return mail.where((m) => since == null || !m.at.isBefore(since)).toList();
  }
}

String _alert(int rupees, {String shop = 'AMAZON'}) =>
    'Rs.$rupees.00 has been debited from your HDFC Bank Credit Card ending 1111 towards $shop on 11 Dec, 2026';

RawSms _sms(int rupees, DateTime at) =>
    RawSms('VM-HDFCBK-S', _alert(rupees), at);
RawSms _mail(int rupees, DateTime at) =>
    RawSms('ML-HDFCBK', 'Alert. ${_alert(rupees)}', at);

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

/// Records instead of showing (no Android in tests).
class _Notes extends AlertNotifier {
  final confirmed = <String>[];
  @override
  Future<void> init({void Function(String deepLink)? onTap}) async {}
  @override
  Future<void> showConfirmation(PaymentConfirmation c) async =>
      confirmed.add(c.transactionId);
}

void main() {
  late ClutchDb db;
  late RealClutchRepository repo;
  late _Inbox inbox;
  late _Gmail gmail;

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    inbox = _Inbox();
    gmail = _Gmail();
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      gmail: gmail,
    );
    await repo.saveCard(
      const UserCard(
        id: 'cb',
        catalogueCardId: 'testbank-cashback',
        bank: 'HDFC Bank',
        name: 'Cashback',
        last4: '1111',
        network: CardNetwork.visa,
        billingDay: 10,
        dueDay: 30,
        anniversaryMonth: 3,
      ),
    );
    await repo.importSmsHistory().last; // sets the SMS sync point
  });
  tearDown(() => db.close());

  Future<List<Transaction>> txns() =>
      repo.watchTransactions(const TransactionQuery()).first;

  final t0 = DateTime(2026, 12, 11, 10);

  test(
    'a background job reads new bank email (no SMS for ₹500 and below)',
    () async {
      expect(await repo.connectGmail(), isTrue);
      gmail.mail.add(_mail(180, _now.subtract(const Duration(minutes: 1))));
      await runBackgroundTask(taskSmsArrived, repo, _Notes());
      final all = await txns();
      expect(all, hasLength(1));
      expect(all.single.amountPaise, 18000);
    },
  );

  test('one month by SMS, email and statement PDF counts as one', () async {
    final d = t0; // the alert text says 11 Dec
    // ₹250 and ₹20 by SMS and email; a second ₹20 and a ₹90 by email only
    // (no SMS for small payments); the statement lists all four.
    inbox.msgs
      ..add(_sms(250, d))
      ..add(_sms(20, d.add(const Duration(hours: 2))));
    await repo.syncSms();
    gmail.mail
      ..add(_mail(250, d.add(const Duration(minutes: 2))))
      ..add(_mail(20, d.add(const Duration(hours: 2, minutes: 1))))
      ..add(_mail(20, d.add(const Duration(hours: 5))))
      ..add(_mail(90, d.add(const Duration(hours: 6))));
    expect(await repo.connectGmail(), isTrue);
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      gmail: gmail,
      entry: _Pdf(
        [
          'Card No: 4321 XXXX XXXX 1111',
          'Statement Date : 11/12/2026',
          'Payment Due Date : 30/12/2026',
          'Total Amount Due : Rs. 380.00',
          '11/12/2026  AMAZON  250.00',
          '11/12/2026  AMAZON  20.00',
          '11/12/2026  AMAZON  20.00',
          '11/12/2026  AMAZON  90.00',
        ].join('\n'),
      ),
    );
    expect((await r.pickStatements()).single.added, 0);
    final all = await txns();
    expect([for (final t in all) t.amountPaise]..sort(), [
      2000,
      2000,
      9000,
      25000,
    ]);
  });

  test('statements found in Gmail are read like picked files', () async {
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: inbox,
      gmail: gmail,
      entry: _Pdf(
        [
          'Card No: 4321 XXXX XXXX 1111',
          'Statement Date : 10/12/2026',
          'Payment Due Date : 30/12/2026',
          'Total Amount Due : Rs. 640.00',
          '02/12/2026  SWIGGY BANGALORE  640.00',
        ].join('\n'),
      ),
    );
    expect(await r.findMailStatements(), isEmpty); // Gmail not connected
    await r.connectGmail();
    gmail.pdfs = ['statement-mail-1-0.pdf'];
    final found = await r.findMailStatements();
    expect(found.single.cardId, 'cb');
    expect(found.single.added, 1);
    gmail.lost = true;
    expect(await r.findMailStatements(), isEmpty);
    expect(await r.gmailConnected(), isFalse);
  });

  test('small payments notice until Gmail is connected or dismissed', () async {
    expect(await repo.smallPaymentsNotice(), startsWith('From 1 January'));
    await repo.connectGmail();
    expect(await repo.smallPaymentsNotice(), isNull);
    await repo.disconnectGmail();
    expect(await repo.smallPaymentsNotice(), isNotNull);
    await repo.dismissSmallPaymentsNotice();
    expect(await repo.smallPaymentsNotice(), isNull);
  });

  test('the SMS and the email of one payment count once', () async {
    inbox.msgs.add(_sms(250, t0));
    await repo.syncSms();
    gmail.mail.add(_mail(250, t0.add(const Duration(minutes: 3))));
    expect(await repo.connectGmail(), isTrue);
    final all = await txns();
    expect(all, hasLength(1));
    expect(all.single.id, startsWith('sms-'));
    expect(all.single.methodId, 'cb');
  });

  test(
    'a card check\'s ₹2 hold and the bank\'s nameless reversal pair up',
    () async {
      gmail.mail.addAll([
        RawSms(
          'ML-KOTAKB',
          'Card online transaction- Successful. Dear Customer, Your transaction of Rs.2.00 on GOOGLE CLOUD using Kotak Bank Debit Card XX1234 on 11/12/2026 09:00:00 from your account XX5678 has been processed.',
          t0,
        ),
        RawSms(
          'ML-KOTAKB',
          'Notification regarding your recent transaction. Dear Customer, Thank you for using Kotak Debit Card. The amount of Rs. 2.00 has been credited to your Kotak Bank Account XXXXXX5678 against your recent Debit Card transaction with RRN 633011223344.',
          t0.add(const Duration(hours: 5)),
        ),
      ]);
      expect(await repo.connectGmail(), isTrue);
      final all = await txns();
      final hold = all.singleWhere((t) => t.direction == TxnDirection.spend);
      final back = all.singleWhere((t) => t.direction != TxnDirection.spend);
      expect(back.refundOfId, hold.id);
    },
  );

  test('email first, then the SMS: still one', () async {
    gmail.mail.add(_mail(250, t0));
    await repo.connectGmail();
    inbox.msgs.add(_sms(250, t0.add(const Duration(minutes: 2))));
    await repo.syncSms();
    final all = await txns();
    expect(all, hasLength(1));
    expect(all.single.id, startsWith('mail-'));
  });

  test(
    'a heavy user: 6 payments a day for 150 days, each counted once',
    () async {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      String alert(int rupees, DateTime d, String shop) =>
          'Rs.$rupees.00 has been debited from your HDFC Bank Credit Card '
          'ending 1111 towards $shop on ${d.day} ${months[d.month - 1]}, '
          '${d.year}';
      // Two ₹20 teas 5 minutes apart, the same shop twice, bigger ones later.
      const day = [
        (8, 0, 20, 'CHAI POINT'),
        (8, 5, 20, 'CHAI POINT'),
        (13, 10, 35, 'SWIGGY'),
        (13, 40, 150, 'SWIGGY'),
        (18, 0, 499, 'AMAZON'),
        (21, 30, 1200, 'BIGBASKET'),
      ];
      final byMonth = <int, int>{};
      var count = 0;
      final start = DateTime(
        _now.year,
        _now.month,
        _now.day,
      ).subtract(const Duration(days: 150));
      for (var i = 0; i < 150; i++) {
        final d = start.add(Duration(days: i));
        for (final (h, m, rupees, shop) in day) {
          final at = DateTime(d.year, d.month, d.day, h, m);
          gmail.mail.add(RawSms('ML-HDFCBK', alert(rupees, at, shop), at));
          // The last week's payments also arrive by SMS, a minute later.
          if (i >= 143) {
            inbox.msgs.add(
              RawSms(
                'VM-HDFCBK-S',
                alert(rupees, at, shop),
                at.add(const Duration(minutes: 1)),
              ),
            );
          }
          byMonth[at.month] = (byMonth[at.month] ?? 0) + rupees * 100;
          count++;
        }
      }
      expect(await repo.connectGmail(), isTrue);
      await repo.syncSms();
      final all = await repo
          .watchTransactions(const TransactionQuery(includeExcluded: true))
          .first;
      expect(all, hasLength(count));
      final got = <int, int>{};
      for (final t in all) {
        got[t.at.month] = (got[t.at.month] ?? 0) + t.amountPaise;
      }
      expect(got, byMonth);
    },
  );

  test('two ₹20 teas stay two, by SMS and by email', () async {
    inbox.msgs
      ..add(_sms(20, t0))
      ..add(_sms(20, t0.add(const Duration(minutes: 5))));
    await repo.syncSms();
    gmail.mail
      ..add(_mail(20, t0.add(const Duration(minutes: 1))))
      ..add(_mail(20, t0.add(const Duration(minutes: 6))));
    await repo.connectGmail();
    expect(await txns(), hasLength(2));
  });

  test('a small payment with no SMS comes in by email', () async {
    gmail.mail.add(_mail(150, t0));
    await repo.connectGmail();
    final all = await txns();
    expect(all.single.amountPaise, 15000);
    expect(all.single.methodId, 'cb');
    // Syncing again reads nothing twice.
    await repo.syncGmail();
    expect(await txns(), hasLength(1));
  });

  test('a Pay tap confirmed by SMS isn\'t added again by its email', () async {
    final at = _now.subtract(const Duration(minutes: 1));
    await repo.startPayment(
      Purchase(
        merchant: const Merchant(
          name: 'Swiggy',
          category: SpendCategory.dining,
          confidence: 0.95,
        ),
        amountPaise: rupees(560),
        channel: PayChannel.upiQr,
        at: at,
      ),
      suggestedMethodId: 'cb',
    );
    inbox.msgs.add(_sms(560, _now));
    await repo.syncSms();
    expect(await txns(), hasLength(1));
    gmail.mail.add(_mail(560, _now.add(const Duration(minutes: 4))));
    await repo.connectGmail();
    expect(await txns(), hasLength(1));
  });

  test(
    'a Pay tap confirmed by email isn\'t added again by a late SMS',
    () async {
      await repo.startPayment(
        Purchase(
          merchant: const Merchant(
            name: 'Swiggy',
            category: SpendCategory.dining,
            confidence: 0.95,
          ),
          amountPaise: rupees(560),
          channel: PayChannel.upiQr,
          at: _now,
        ),
        suggestedMethodId: 'cb',
      );
      gmail.mail.add(_mail(560, _now.add(const Duration(minutes: 1))));
      await repo.connectGmail();
      expect(await txns(), hasLength(1));
      inbox.msgs.add(_sms(560, _now.add(const Duration(minutes: 9))));
      await repo.syncSms();
      expect(await txns(), hasLength(1));
    },
  );

  test('status, losing access, and disconnecting', () async {
    expect((await repo.watchDataSources().first).gmailConnected, isFalse);
    await repo.connectGmail();
    final s = await repo.watchDataSources().first;
    expect(s.gmailConnected, isTrue);
    expect(s.lastGmailSyncAt, _now);
    gmail.lost = true;
    await repo.syncGmail();
    expect((await repo.watchDataSources().first).gmailConnected, isFalse);
    gmail.lost = false;
    await repo.connectGmail();
    await repo.disconnectGmail();
    expect(gmail.revoked, ['pass']);
    expect(await repo.gmailConnected(), isFalse);
  });

  group('Gmail API message', () {
    Map<String, Object?> msg(String auth, String from, String html) => {
      'internalDate': '${t0.millisecondsSinceEpoch}',
      'payload': {
        'mimeType': 'multipart/alternative',
        'headers': [
          {'name': 'Authentication-Results', 'value': auth},
          {'name': 'From', 'value': from},
          {'name': 'Subject', 'value': 'Alert: card used'},
        ],
        'parts': [
          {
            'mimeType': 'text/plain',
            'body': {'data': base64Url.encode(utf8.encode('View in browser'))},
          },
          {
            'mimeType': 'text/html',
            'body': {'data': base64Url.encode(utf8.encode(html))},
          },
        ],
      },
    };
    const pass =
        'mx.google.com; dmarc=pass (p=REJECT) header.from=hdfcbank.net';

    test('a checked bank email becomes a bank message', () {
      final m = GmailSource.fromGmail(
        msg(pass, 'HDFC Bank <alerts@hdfcbank.net>', '<p>${_alert(99)}</p>'),
      )!;
      expect(m.sender, 'ML-HDFCBK');
      expect(m.at, t0);
      expect(m.body, startsWith('Alert: card used. Rs.99.00 has been debited'));
      expect(parseSms(m.sender, m.body, m.at)!.amountPaise, 9900);
    });

    test('statement PDFs only from a checked bank email', () {
      Map<String, Object?> withPdf(String auth) {
        final m = msg(auth, 'HDFC Bank <alerts@hdfcbank.net>', 'Statement');
        (m['payload']! as Map)['parts'] = [
          {
            'mimeType': 'application/octet-stream',
            'filename': 'Statement_Dec.PDF',
            'body': {'attachmentId': 'att1', 'size': 1000},
          },
          {
            'mimeType': 'image/png',
            'filename': 'logo.png',
            'body': {'attachmentId': 'att2'},
          },
        ];
        return m;
      }

      expect(GmailSource.statementAttachments(withPdf(pass)), ['att1']);
      expect(
        GmailSource.statementAttachments(
          withPdf('mx.google.com; dmarc=fail header.from=hdfcbank.net'),
        ),
        isEmpty,
      );
    });

    test('a forged one is dropped', () {
      expect(
        GmailSource.fromGmail(
          msg(
            'mx.google.com; dmarc=fail header.from=hdfcbank.net',
            'alerts@hdfcbank.net',
            _alert(99),
          ),
        ),
        isNull,
      );
    });
  });
}
