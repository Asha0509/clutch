import 'dart:convert';
import 'dart:io';

import 'package:clutch/data/db.dart';
import 'package:clutch/data/usage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers like PocketBase: testers by device, events once per id.
class _Server {
  late HttpServer http;
  final testers = <String, Map<String, dynamic>>{};
  final events = <Map<String, dynamic>>[];
  var down = false;

  Future<String> start() async {
    http = await HttpServer.bind('127.0.0.1', 0);
    http.listen((r) async {
      final text = await utf8.decoder.bind(r).join();
      final b = text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>;
      final (status, body) = _answer(r, b);
      r.response.statusCode = status;
      if (body != null) r.response.write(jsonEncode(body));
      await r.response.close();
    });
    return 'http://127.0.0.1:${http.port}';
  }

  (int, Object?) _answer(HttpRequest r, Map<String, dynamic> b) {
    if (down) return (503, {});
    final path = r.uri.path.replaceFirst('/api/collections/', '');
    final token = r.headers.value('Authorization');
    if (path == 'testers/records') {
      if (testers.containsKey(b['device'])) return (400, {});
      testers[b['device'] as String] = {...b, 'id': 'id-${b['device']}'};
      return (200, {});
    }
    if (path == 'testers/auth-with-password') {
      final t = testers[b['identity']];
      if (t == null || t['password'] != b['password']) return (400, {});
      return (
        200,
        {
          'token': t['id'],
          'record': {'id': t['id']},
        },
      );
    }
    if (path == 'events/records') {
      if (token == null || token != b['tester']) return (403, {});
      if (events.any((e) => e['id'] == b['id'])) return (400, {});
      events.add(b);
      return (200, {});
    }
    if (r.method == 'DELETE' && path == 'testers/records/$token') {
      testers.removeWhere((_, t) => t['id'] == token);
      events.removeWhere((e) => e['tester'] == token);
      return (204, null);
    }
    return (404, {});
  }
}

void main() {
  late _Server server;
  late ClutchDb db;
  late Directory dir;
  late Usage usage;

  setUp(() async {
    server = _Server();
    dir = Directory.systemTemp.createTempSync('usage');
    db = ClutchDb(NativeDatabase.memory());
    usage = Usage(
      db,
      server: await server.start(),
      queueFile: () async => File('${dir.path}/q'),
      version: () async => '0.2.0',
    );
  });
  tearDown(() async {
    await usage.flush();
    await db.close();
    await server.http.close(force: true);
    dir.deleteSync(recursive: true);
  });

  test(
    'nothing is kept or sent before signing in, or with sharing off',
    () async {
      await usage.log(UsageKind.open, 'app');
      expect(await usage.waiting(), isEmpty);
      await usage.signIn('a@b.in', shareUsage: false);
      await usage.log(UsageKind.open, 'app');
      await usage.flush();
      expect(await usage.waiting(), isEmpty);
      expect(server.events, isEmpty);
    },
  );

  test('offline: kept, then sent once when the server is back', () async {
    server.down = true;
    await usage.signIn(' A@b.in ', shareUsage: true);
    await usage.log(UsageKind.screen, '/card/:id');
    await usage.flush();
    expect(await usage.waiting(), hasLength(1));
    expect(server.testers, isEmpty);

    server.down = false;
    await usage.flush();
    await usage.flush();
    expect(server.testers.values.single['contact'], 'a@b.in');
    expect(server.events.single['name'], '/card/:id');
    expect(await usage.waiting(), isEmpty);
  });

  test(
    'only agreed fields leave the phone, and no private text fits',
    () async {
      await usage.signIn('a@b.in', shareUsage: true);
      await usage.flush();
      server.down = true;
      await usage.log(UsageKind.screen, 'Paid ₹450 to Ravi@ybl');
      await usage.crash(
        const FormatException('Rs 4,500 spent on card 1234 at CROMA'),
        StackTrace.fromString(
          '#0 x (package:clutch/data/real_ledger.dart:120:4)',
        ),
      );
      final sent = [
        for (final l in await usage.waiting()) jsonDecode(l) as Map,
      ];
      expect(sent.single['name'], 'FormatException data/real_ledger.dart:120');
      expect(sent.single.keys.toSet(), {
        'id',
        'kind',
        'name',
        'count',
        'at',
        'app',
        'android',
      });
      expect(sent.toString(), isNot(contains('CROMA')));
    },
  );

  test('deleting offline removes the server copy later', () async {
    await usage.signIn('a@b.in', shareUsage: true);
    await usage.log(UsageKind.open, 'app');
    await usage.flush();
    await usage.flush();
    expect(server.events, hasLength(1));

    server.down = true;
    await usage.deleteAccount();
    expect(await usage.account(), isNull);
    expect(server.testers, hasLength(1));
    await expectLater(
      usage.signIn('a@b.in', shareUsage: true),
      throwsStateError,
    );

    server.down = false;
    await usage.flush();
    expect(server.testers, isEmpty);
    expect(server.events, isEmpty);
    expect(await db.select(db.settings).get(), isEmpty);
  });

  test(
    'log out stops sending; the same email comes back as one tester',
    () async {
      await usage.signIn('a@b.in', shareUsage: true);
      await usage.flush();
      await usage.signOut();
      await usage.log(UsageKind.open, 'app');
      expect(await usage.account(), isNull);
      expect(await usage.waiting(), isEmpty);
      await usage.signIn('a@b.in', shareUsage: true);
      await usage.flush();
      expect(server.testers, hasLength(1));
    },
  );

  test('logging out before the first connection never registers', () async {
    server.down = true;
    await usage.signIn('a@b.in', shareUsage: true);
    await usage.flush();
    await usage.signOut();
    server.down = false;
    await usage.flush();
    expect(server.testers, isEmpty);
  });

  test('bad emails are refused; no server means no login', () async {
    for (final bad in ['', 'a', 'a@b', 'a b@c.in']) {
      expect(() => usage.signIn(bad, shareUsage: true), throwsArgumentError);
    }
    final off = Usage(
      db,
      server: '',
      queueFile: () async => File('${dir.path}/q'),
      version: () async => null,
    );
    expect(off.available, isFalse);
  });
}
