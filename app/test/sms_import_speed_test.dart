// A busy phone: thousands of shop and OTP messages from letter senders, a
// few hundred from the bank. The history import must stay quick, and an
// interrupted one must not stop later syncs.
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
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
  _Inbox(this.msgs);
  final List<RawSms> msgs;
  @override
  Future<SmsAccess> status() async => SmsAccess.granted;
  @override
  Future<List<RawSms>> inbox(DateTime since) async =>
      msgs.where((m) => !m.at.isBefore(since)).toList();
}

List<RawSms> _busyPhone() {
  final out = <RawSms>[];
  final start = _now.subtract(const Duration(days: 170));
  for (var i = 0; i < 6000; i++) {
    final at = start.add(Duration(minutes: 40 * i));
    out.add(
      RawSms(
        'VM-SWIGGY-P',
        'Your order #$i is on the way. Rs.${100 + i % 50} off next time!',
        at,
      ),
    );
    if (i % 3 == 0) {
      out.add(RawSms('AX-AMAZON-T', '$i is your OTP for login.', at));
    }
    if (i % 20 == 0) {
      out.add(
        RawSms(
          'VM-HDFCBK-S',
          'Rs.${100 + i % 90}.00 spent on HDFC Bank Card XX1111 at SHOP$i on 08-12-26. Avl bal: Rs.40,000',
          at,
        ),
      );
    }
  }
  return out;
}

void main() {
  test('a busy phone imports quickly', () async {
    final db = ClutchDb(NativeDatabase.memory());
    final repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      sms: _Inbox(_busyPhone()),
    );
    final sw = Stopwatch()..start();
    final last = await repo.importSmsHistory().last;
    sw.stop();
    // ignore: avoid_print
    print(
      'import: ${sw.elapsedMilliseconds} ms, ${last.total} messages looked at, ${last.transactions} payments',
    );
    expect(last.transactions, 300);
    await db.close();
  });

  test(
    'an import tapped during the one on opening reports the total',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        sms: _Inbox(_busyPhone()),
      );
      final onOpen = repo.syncSms();
      final tapped = await repo.importSmsHistory().last;
      expect(await onOpen + tapped.transactions, 300);
      expect(tapped.totalPayments, 300);
      await db.close();
    },
  );
}
