// Fuzz the whole path a stranger's message takes: SMS and email → parse →
// save → match → questions → every main screen's data. Fixed seed, so a
// failure reproduces. FUZZ_SEED / FUZZ_ROUNDS change it.
import 'dart:io';
import 'dart:math';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/gmail.dart';
import 'package:clutch/data/platform/sms.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();
final _now = DateTime(2026, 12, 19, 10);
final _seed = int.tryParse(Platform.environment['FUZZ_SEED'] ?? '') ?? 20261219;
final _rounds = int.tryParse(Platform.environment['FUZZ_ROUNDS'] ?? '') ?? 300;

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
  @override
  Future<List<String>> statementPdfs(String token, {int max = 24}) async =>
      const [];
  @override
  Future<String?> token({required bool interactive}) async => 'pass';
  @override
  Future<void> revoke(String token) async {}
  @override
  Future<List<RawSms>> bankMail(
    String token, {
    DateTime? since,
    int max = 400,
  }) async => mail;
}

const _odd = [
  '\u200b', '₹', 'Rs.', '-', ',', '.', '\n', '/', '@', 'XX', 'Cr', //
  '99999999999', '0.00', 'refund', 'reversal', 'declined', 'autopay',
];

String _mutate(Random r, String s, List<String> pool) {
  final i = r.nextInt(s.length + 1);
  return switch (r.nextInt(5)) {
    0 => s.substring(0, i) + _odd[r.nextInt(_odd.length)] + s.substring(i),
    1 => s.substring(0, i) + s.substring(min(s.length, i + 1 + r.nextInt(15))),
    2 => s.replaceAllMapped(
      RegExp(r'\d'),
      (m) => r.nextInt(4) == 0 ? '${r.nextInt(10)}' : m.group(0)!,
    ),
    3 => s.substring(0, i) + pool[r.nextInt(pool.length)].substring(0, 40),
    _ => s,
  };
}

void main() {
  test(
    'random bank messages never break saving, matching or any screen',
    () async {
      final pool = [
        for (final f in Directory(
          '../packages/clutch_engine/test/fixtures/sms',
        ).listSync().whereType<File>())
          for (final l in f.readAsLinesSync())
            if (l.startsWith('sms: ') && l.length > 50) l.substring(5),
      ];
      const senders = [
        'VM-HDFCBK', 'AX-KOTAKB', 'JM-ICICIT', 'AD-SBICRD', 'VK-AXISBK', //
        'ML-KOTAKB', 'ML-HDFCBK', 'VM-YESBNK', 'BP-FEDBNK', '+919876543210',
      ];
      final r = Random(_seed);
      final db = ClutchDb(NativeDatabase.memory());
      final inbox = _Inbox();
      final gmail = _Gmail();
      final repo = RealClutchRepository(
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
          bank: 'Kotak Mahindra Bank',
          name: 'Cashback',
          last4: '1234',
          network: CardNetwork.visa,
          billingDay: 10,
          dueDay: 30,
          anniversaryMonth: 3,
        ),
      );
      for (var n = 0; n < _rounds; n++) {
        var s = pool[r.nextInt(pool.length)];
        for (var k = 0; k <= r.nextInt(3); k++) {
          s = _mutate(r, s, pool);
        }
        // Mostly the last 180 days; some from the future or long ago.
        final at = _now.subtract(
          Duration(
            minutes:
                r.nextInt(180 * 24 * 60) - (r.nextInt(20) == 0 ? 500000 : 0),
          ),
        );
        final m = RawSms(senders[r.nextInt(senders.length)], s, at);
        (m.sender.startsWith('ML-') ? gmail.mail : inbox.msgs).add(m);
        // Exact repeats: the same alert by SMS and email, or sent twice.
        if (r.nextInt(6) == 0) inbox.msgs.add(RawSms(m.sender, s, at));
      }
      await repo.importSmsHistory().last;
      await repo.connectGmail();
      await repo.syncSms();

      // Answer every question with each kind of choice, as a person might.
      for (var round = 0; round < 3; round++) {
        final qs = await repo.watchPaymentQuestions().first;
        for (final q in qs) {
          if (q.choices.isEmpty) continue;
          await repo.answerPaymentQuestion(
            q.id,
            q.choices[r.nextInt(q.choices.length)].id,
          );
        }
      }

      final txns = await repo.watchTransactions(const TransactionQuery()).first;
      expect(txns, isNotEmpty);
      expect({for (final t in txns) t.id}, hasLength(txns.length));
      for (final t in txns) {
        expect(t.amountPaise, greaterThan(0), reason: t.rawMerchant);
        expect(t.amountPaise, lessThan(100000000000), reason: t.rawMerchant);
      }
      // Every screen's data loads.
      await repo.watchDashboard().first;
      await repo.watchSpends(DateTime(2026, 1), _now).first;
      await repo.watchCardDetail('cb').first;
      await repo.watchInsights(Period.month).first;
      await repo.watchInsightsFeed().first;
      await repo.watchBankFeed().first;
      await repo.watchDataSources().first;
      await repo.debugReport();
      await repo.unparsedSmsReport();
      final backup = await repo.exportBackup('passphrase-123');
      await repo.importBackup(backup, 'passphrase-123');
      expect(
        await repo.watchTransactions(const TransactionQuery()).first,
        hasLength(txns.length),
      );
      await db.close();
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
