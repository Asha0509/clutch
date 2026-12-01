import 'dart:convert';
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// The plan's weeks 4–5 "done when": a real bank change flows from the
// published catalogue to an alert on the phone, priced for this user.
void main() {
  final fixture = File(
    '../packages/clutch_engine/test/fixtures/catalogue_example.json',
  ).readAsStringSync();

  /// The bank cuts the partner rate 5% → 1% in a newer catalogue.
  String changed() {
    final j = jsonDecode(fixture) as Map<String, dynamic>;
    j['version'] = '2026.12.12-1';
    j['changes'] = [];
    (((j['cards'] as List)[0] as Map)['earn'] as List)[0]['rate_pct'] = 1;
    return jsonEncode(j);
  }

  test('new catalogue → conditional GET → priced bank-change alert', () async {
    final body = changed();
    var requests = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) {
      requests++;
      if (req.headers.value('if-none-match') == '"v2"') {
        req.response.statusCode = HttpStatus.notModified;
      } else {
        req.response.headers.set('etag', '"v2"');
        req.response.write(body);
      }
      req.response.close();
    });
    addTearDown(() => server.close(force: true));

    var now = DateTime(2026, 12, 11, 19, 40);
    final db = ClutchDb(NativeDatabase.memory());
    addTearDown(db.close);
    final store = CatalogueStore(
      db,
      loadSeed: () async => fixture,
      url: 'http://${server.address.host}:${server.port}/catalogue.json',
    );
    final repo = RealClutchRepository(db, store, clock: () => now);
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
    // ₹6,000 at Amazon on the 1st of Oct, Nov and Dec.
    for (final m in [10, 11, 12]) {
      await repo.confirmPayment(
        Purchase(
          amountPaise: rupees(6000),
          merchant: const Merchant(
            name: 'Amazon',
            category: SpendCategory.electronics,
            mcc: '5399',
          ),
          channel: PayChannel.online,
          at: DateTime(2026, m, 1),
        ),
        methodId: 'cb',
      );
    }

    expect(await store.refresh(now: now), isTrue);
    expect(requests, 1);
    expect((await repo.catalogueInfo()).version, '2026.12.12-1');

    // Old 5% = 3 × ₹300 = ₹900; new 1% = 3 × ₹60 = ₹180 → ₹720 per 90 days
    // × 365/90 = ₹2,920 a year.
    final alert = (await repo.watchAlerts().first).firstWhere(
      (a) => a.kind == AlertKind.bankChange,
    );
    expect(alert.impactPaisePerYear, rupees(2920));
    final change = await repo.bankChange(
      alert.deepLink.replaceFirst('/bank-change/', ''),
    );
    expect(change.diffs.single.after, '1%');

    // Under 6 h: no request. Later: conditional GET → 304, nothing changes.
    expect(await store.refresh(now: now), isFalse);
    expect(requests, 1);
    now = now.add(const Duration(hours: 7));
    expect(await store.refresh(now: now), isFalse);
    expect(requests, 2);
  });
}
