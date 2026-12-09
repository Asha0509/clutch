import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'db.dart';

/// Where phones fetch the catalogue: the public clutch-data repo.
const catalogueUrl =
    'https://raw.githubusercontent.com/Asha0509/clutch-data/main/catalogue.signed.json';

/// Public half of the offline key that signs the card data
/// (`pipeline/sign_catalogue.py`). Whoever takes over the repo or the network still
/// can't change a rule on a phone.
const cataloguePublicKey = 'qPXYrCfW9Bl2jV12xMnYqbtV+dGo2mU9YO9YXEg6Ljk=';

/// The card data inside a signed file. Throws [FormatException] unless the
/// signature fits the exact text.
Future<String> openSigned(String file, String publicKey) async {
  final j = jsonDecode(file) as Map<String, dynamic>;
  final text = j['catalogue'] as String;
  final ok = await Ed25519().verify(
    utf8.encode(text),
    signature: Signature(
      base64Decode(j['sig'] as String),
      publicKey: SimplePublicKey(
        base64Decode(publicKey),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!ok) throw const FormatException('Card data is not signed by Clutch');
  return text;
}

/// Seed shipped inside the APK, used until the first fetch succeeds.
const seedAsset = 'lib/data/seed/catalogue.json';

/// The catalogue in use: cached in the DB, else the bundled seed.
class CatalogueStore {
  CatalogueStore(
    this.db, {
    Future<String> Function()? loadSeed,
    this.url = catalogueUrl,
    this.publicKey = cataloguePublicKey,
  }) : _loadSeed = loadSeed ?? (() => rootBundle.loadString(seedAsset));

  /// Where to fetch from (tests point it at a local server).
  final String url;
  final String publicKey;

  final ClutchDb db;
  final Future<String> Function() _loadSeed;
  Catalogue? _current;
  Catalogue? _previous;

  Future<CatalogueCacheData?> _row() => (db.select(
    db.catalogueCache,
  )..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<Catalogue> current() async {
    if (_current != null) return _current!;
    final row = await _row();
    if (row != null) {
      _current = _parse(row.json);
      _previous = row.previousJson == null ? null : _parse(row.previousJson!);
    } else {
      final seed = await _loadSeed();
      _current = _parse(seed);
      await db
          .into(db.catalogueCache)
          .insertOnConflictUpdate(
            CatalogueCacheCompanion.insert(
              json: seed,
              version: _current!.version,
              fetchedAt: _current!.generatedAt,
            ),
          );
    }
    return _current!;
  }

  /// The catalogue before the latest update, if any.
  Future<Catalogue?> previous() async {
    await current();
    return _previous;
  }

  Future<({String version, DateTime fetchedAt})> info() async {
    final c = await current();
    final row = await _row();
    return (version: c.version, fetchedAt: row?.fetchedAt ?? c.generatedAt);
  }

  /// Fetches a newer catalogue with a conditional GET. Returns true if it changed.
  ///
  /// Skips the network if the last check was under 6 hours ago. Never throws:
  /// offline just means the cached catalogue stays in use.
  Future<bool> refresh({DateTime? now}) async {
    final t = now ?? DateTime.now();
    await current();
    final row = await _row();
    if (row?.lastCheckAt != null &&
        t.difference(row!.lastCheckAt!) < const Duration(hours: 6)) {
      return false;
    }
    final http = HttpClient();
    try {
      final req = await http.getUrl(Uri.parse(url));
      if (row?.etag != null) req.headers.set('If-None-Match', row!.etag!);
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode == 304) {
        await res.drain<void>();
        await _touch(t);
        return false;
      }
      if (res.statusCode != 200) {
        await res.drain<void>();
        return false;
      }
      // Unsigned, altered or unreadable: throws, and the old one stays.
      final body = await openSigned(
        await res.transform(utf8.decoder).join(),
        publicKey,
      );
      final next = _parse(body);
      // An old file is still rightly signed: never go back to its rules.
      if (next.version == _current!.version) {
        await _touch(t, etag: res.headers.value('etag'));
        return false;
      }
      // A different file must also be newer (audit run-2: same time, other rules).
      if (!next.generatedAt.isAfter(_current!.generatedAt)) {
        return false;
      }
      await (db.update(db.catalogueCache)..where((r) => r.id.equals(1))).write(
        CatalogueCacheCompanion(
          json: Value(body),
          previousJson: Value(row!.json),
          etag: Value(res.headers.value('etag')),
          version: Value(next.version),
          fetchedAt: Value(t),
          lastCheckAt: Value(t),
        ),
      );
      _previous = _current;
      _current = next;
      return true;
    } on Object {
      return false;
    } finally {
      http.close();
    }
  }

  Future<void> _touch(DateTime t, {String? etag}) =>
      (db.update(db.catalogueCache)..where((r) => r.id.equals(1))).write(
        CatalogueCacheCompanion(
          lastCheckAt: Value(t),
          fetchedAt: Value(t),
          etag: etag == null ? const Value.absent() : Value(etag),
        ),
      );

  static Catalogue _parse(String s) =>
      Catalogue.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
