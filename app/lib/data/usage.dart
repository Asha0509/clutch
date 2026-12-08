import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:clutch_contract/clutch_contract.dart';

import 'db.dart';

/// Our server's address, set at build time (`--dart-define=CLUTCH_SERVER=...`).
/// Empty: no login, nothing is ever sent.
const clutchServer = String.fromEnvironment('CLUTCH_SERVER');

/// What may be sent (SPEC §1.4). Adding one needs the founder's yes.
enum UsageKind { open, session, screen, setup, suggestions, rating, crash }

/// The tester's account and the usage events they agreed to send.
///
/// Every event is a [UsageKind], a name from the app's own code and a count:
/// there is no field an amount, shop, SMS or card number could travel in.
/// Saved in a file first, sent when there is network, never throws.
class Usage {
  Usage(
    this.db, {
    required this.queueFile,
    required this.version,
    this.server = clutchServer,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ClutchDb db;
  final Future<File> Function() queueFile;

  /// App version, for "errors by version".
  final Future<String?> Function() version;
  final String server;
  final DateTime Function() _clock;
  static final _rng = Random.secure();

  static const accountKey = 'account';
  static const _keep = 1000;

  /// Letters, digits and what routes and code places need. The server checks
  /// the same pattern.
  static final _name = RegExp(r'^[A-Za-z0-9_:/.\- ]{1,120}$');
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  bool get available =>
      server.startsWith('https://') || server.startsWith('http://127.0.0.1');

  // --- account ---

  Future<Map<String, dynamic>?> _load() async {
    final row = await (db.select(
      db.settings,
    )..where((s) => s.key.equals(accountKey))).getSingleOrNull();
    return row == null ? null : jsonDecode(row.value) as Map<String, dynamic>;
  }

  Future<void> _save(Map<String, dynamic> a) => db
      .into(db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(key: accountKey, value: jsonEncode(a)),
      );

  Future<void> _forget() =>
      (db.delete(db.settings)..where((s) => s.key.equals(accountKey))).go();

  static bool _signedIn(Map<String, dynamic>? a) =>
      a != null && a['out'] != true && a['deleted'] != true;

  Future<ClutchAccount?> account() async {
    final a = await _load();
    return _signedIn(a)
        ? ClutchAccount(
            email: a!['email'] as String,
            sharesUsage: a['on'] as bool,
          )
        : null;
  }

  /// Works offline: the server hears about it on the next [flush]. The email
  /// is a label, not a key: this phone signs in with its own random secret.
  Future<void> signIn(String email, {required bool shareUsage}) async {
    final e = email.trim().toLowerCase();
    if (e.length > 254 || !_email.hasMatch(e)) {
      throw ArgumentError('Enter a valid email address');
    }
    final old = await _load();
    if (old?['deleted'] == true) await flush(); // finish the deletion first
    final still = await _load();
    if (still?['deleted'] == true) {
      throw StateError('Connect to the internet to finish deleting first');
    }
    final same = still != null && still['email'] == e;
    await _clearQueue();
    await _save({
      if (same) ...still else ...{'device': _random(24), 'secret': _random(40)},
      'email': e,
      'on': shareUsage,
      'out': false,
    });
    unawaited(flush());
  }

  Future<void> signOut() async {
    final a = await _load();
    if (a != null) await _save({...a, 'out': true});
    await _clearQueue();
  }

  Future<void> setSharing(bool on) async {
    final a = await _load();
    if (a == null) return;
    await _save({...a, 'on': on});
    if (!on) await _clearQueue();
  }

  /// Gone from the phone at once; the server copy on this or the next [flush].
  Future<void> deleteAccount() async {
    final a = await _load();
    if (a == null) return;
    await _save({
      for (final k in ['device', 'secret', 'id'])
        if (a[k] != null) k: a[k],
      'deleted': true,
    });
    await _clearQueue();
    await flush();
  }

  // --- events ---

  Future<void> _tail = Future.value();

  /// One file operation at a time.
  Future<T> _locked<T>(Future<T> Function() f) {
    final r = _tail.then((_) => f());
    _tail = r.then((_) {}, onError: (_) {});
    return r;
  }

  Future<List<String>> _lines() async {
    final f = await queueFile();
    return await f.exists()
        ? (await f.readAsLines()).where((l) => l.isNotEmpty).toList()
        : [];
  }

  Future<void> _write(List<String> lines) async =>
      (await queueFile()).writeAsString(lines.map((l) => '$l\n').join());

  Future<void> _clearQueue() => _locked(() => _write(const []));

  Future<void> log(UsageKind kind, String name, {int count = 1}) async {
    try {
      if (!available || !_name.hasMatch(name)) return;
      if ((await account())?.sharesUsage != true) return;
      final line = jsonEncode({
        'id': _random(15),
        'kind': kind.name,
        'name': name,
        'count': count,
        'at': _clock().toUtc().toIso8601String(),
        'app': await version() ?? '?',
        'android': _android(),
      });
      await _locked(() async {
        final all = [...await _lines(), line];
        await _write(all.skip(max(0, all.length - _keep)).toList());
      });
    } on Object {
      // counting must never break the app
    }
  }

  /// The error's type and where in our code it happened. Never its message,
  /// which can hold the text that failed to parse.
  Future<void> crash(Object error, StackTrace? stack) {
    final at = RegExp(r'package:clutch\w*/([\w/]+\.dart):(\d+)')
        .firstMatch(stack?.toString() ?? '');
    final type = error.runtimeType.toString().replaceAll(
      RegExp('[^A-Za-z0-9_]'),
      '',
    );
    final place = at == null ? '' : ' ${at[1]}:${at[2]}';
    final name = '$type$place';
    return log(
      UsageKind.crash,
      name.length > 120 ? name.substring(0, 120) : name,
    );
  }

  /// Exactly what is waiting to be sent, for "See what is sent".
  Future<List<String>> waiting() => _locked(_lines);

  static String _android() {
    final m = RegExp(r'Android (\d+)|(\d+)')
        .firstMatch(Platform.operatingSystemVersion);
    return m?[1] ?? m?[2] ?? '?';
  }

  static String _random(int n) {
    const abc = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return [for (var i = 0; i < n; i++) abc[_rng.nextInt(36)]].join();
  }

  // --- server (PocketBase) ---

  Future<void>? _flushing;

  /// Registers, deletes or sends what is waiting. Offline: keeps it all.
  Future<void> flush() =>
      _flushing ??= _flush().whenComplete(() => _flushing = null);

  Future<void> _flush() async {
    if (!available) return;
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      var a = await _load();
      if (a == null || (a['out'] == true && a['deleted'] != true)) return;
      if (a['id'] == null && a['deleted'] != true) {
        // A repeat after a lost answer is refused as a duplicate: signing in
        // below then finds the account.
        await _call(http, 'POST', 'testers/records', {
          'device': a['device'],
          'password': a['secret'],
          'passwordConfirm': a['secret'],
          'contact': a['email'],
        });
      }
      final auth = await _call(http, 'POST', 'testers/auth-with-password', {
        'identity': a['device'],
        'password': a['secret'],
      });
      if (a['deleted'] == true) {
        if (auth.status == 400) return await _forget(); // never existed
        if (auth.status != 200) return;
        final id = (auth.body['record'] as Map)['id'];
        final gone = await _call(
          http,
          'DELETE',
          'testers/records/$id',
          null,
          token: auth.body['token'] as String,
        );
        if (gone.status == 204 || gone.status == 404) await _forget();
        return;
      }
      if (auth.status != 200) return;
      final id = (auth.body['record'] as Map)['id'] as String;
      final device = a['device'];
      // Read again: they may have signed out or deleted meanwhile.
      a = await _load();
      if (a == null || a['device'] != device) return;
      if (a['id'] != id) await _save({...a, 'id': id});
      for (final line in await waiting()) {
        if ((await account())?.sharesUsage != true) return;
        final sent = await _call(http, 'POST', 'events/records', {
          ...jsonDecode(line) as Map<String, dynamic>,
          'tester': id,
        }, token: auth.body['token'] as String);
        // 400 = already there, or never acceptable: don't send it again.
        if (sent.status != 200 && sent.status != 400) return;
        await _locked(
          () async => _write([
            for (final l in await _lines())
              if (l != line) l,
          ]),
        );
      }
    } on Object {
      // offline or server down: next time
    } finally {
      http.close(force: true);
    }
  }

  Future<({int status, Map<String, dynamic> body})> _call(
    HttpClient http,
    String method,
    String path,
    Map<String, dynamic>? body, {
    String? token,
  }) async {
    final req = await http.openUrl(
      method,
      Uri.parse('$server/api/collections/$path'),
    );
    req.followRedirects = false;
    if (token != null) req.headers.set('Authorization', token);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    final res = await req.close().timeout(const Duration(seconds: 20));
    final text = await res
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 20));
    final json = text.isEmpty ? null : jsonDecode(text);
    return (
      status: res.statusCode,
      body: json is Map<String, dynamic> ? json : <String, dynamic>{},
    );
  }
}
