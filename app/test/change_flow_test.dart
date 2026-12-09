import 'dart:convert';
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// The plan's weeks 4–5 "done when": a real bank change flows from the
// published catalogue to an alert on the phone, priced for this user.
Future<String> _seal(String text, SimpleKeyPair key) async => jsonEncode({
  'sig': base64Encode(
    (await Ed25519().sign(utf8.encode(text), keyPair: key)).bytes,
  ),
  'catalogue': text,
});

Future<String> _public(SimpleKeyPair key) async =>
    base64Encode((await key.extractPublicKey()).bytes);

void main() {
  final fixture = File(
    '../packages/clutch_engine/test/fixtures/catalogue_example.json',
  ).readAsStringSync();

  /// The bank cuts the partner rate 5% → 1% in a newer catalogue.
  String changed() {
    final j = jsonDecode(fixture) as Map<String, dynamic>;
    j['version'] = '2026.12.12-1';
    j['generated_at'] = '2026-12-12T00:00:00Z';
    j['changes'] = [];
    (((j['cards'] as List)[0] as Map)['earn'] as List)[0]['rate_pct'] = 1;
    return jsonEncode(j);
  }

  test('new catalogue → conditional GET → priced bank-change alert', () async {
    final key = await Ed25519().newKeyPair();
    final body = await _seal(changed(), key);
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
      publicKey: await _public(key),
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

  test(
    'unsigned, altered, wrongly signed and old card data is refused',
    () async {
      final key = await Ed25519().newKeyPair();
      final good = await _seal(changed(), key);
      final older = jsonDecode(changed()) as Map<String, dynamic>;
      older['generated_at'] = '2020-01-01T00:00:00Z';
      // Same time as the phone's file, other rules: refused too.
      final sameTime = jsonDecode(changed()) as Map<String, dynamic>;
      sameTime['generated_at'] =
          (jsonDecode(fixture) as Map<String, dynamic>)['generated_at'];
      var body = '';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) => (r.response..write(body)).close());
      addTearDown(() => server.close(force: true));
      final db = ClutchDb(NativeDatabase.memory());
      addTearDown(db.close);
      final store = CatalogueStore(
        db,
        loadSeed: () async => fixture,
        url: 'http://${server.address.host}:${server.port}/',
        publicKey: await _public(key),
      );
      final before = (await store.current()).version;
      for (final bad in [
        changed(),
        good.replaceFirst('2026.12.12-1', '2026.12.12-9'),
        await _seal(changed(), await Ed25519().newKeyPair()),
        await _seal(jsonEncode(older), key),
        await _seal(jsonEncode(sameTime), key),
        '',
      ]) {
        body = bad;
        expect(await store.refresh(), isFalse);
        expect((await store.current()).version, before);
      }
      body = good;
      expect(await store.refresh(), isTrue);
    },
  );

  test('the published file opens with the key in the app', () async {
    final f = File('../../clutch-data/catalogue.signed.json');
    if (!f.existsSync()) return markTestSkipped('clutch-data is not here');
    final text = await openSigned(await f.readAsString(), cataloguePublicKey);
    expect(
      Catalogue.fromJson(jsonDecode(text) as Map<String, dynamic>).cards,
      isNotEmpty,
    );
  });
}
