import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// SPEC §8: the database file is encrypted (sqlite3mc via the sqlite3 hook).
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('clutchdb'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<List<int>> run(File f, String pragma, String sql) async {
    final db = NativeDatabase(f, setup: (d) => d.execute(pragma));
    final e = DatabaseConnection(db).executor;
    await e.ensureOpen(_User());
    final rows = await e.runSelect(sql, const []);
    await e.close();
    return [for (final r in rows) r.values.first as int];
  }

  test('keyed file is not plain SQLite and needs the key', () async {
    final f = File('${dir.path}/a.sqlite');
    await run(f, "PRAGMA key = 'k1'", 'CREATE TABLE t(x)');
    expect(
      String.fromCharCodes(f.readAsBytesSync().take(15)),
      isNot('SQLite format 3'),
    );
    expect(await run(f, "PRAGMA key = 'k1'", 'SELECT count(*) FROM t'), [0]);
    expect(
      run(f, "PRAGMA key = 'wrong'", 'SELECT count(*) FROM sqlite_master'),
      throwsA(anything),
    );
    expect(
      run(f, 'PRAGMA user_version', 'SELECT count(*) FROM sqlite_master'),
      throwsA(anything),
    );
  });

  test('plaintext file is encrypted in place by rekey, data kept', () async {
    final f = File('${dir.path}/b.sqlite');
    final plain = NativeDatabase(f);
    await plain.ensureOpen(_User());
    await plain.runCustom('CREATE TABLE t(x)');
    await plain.runInsert('INSERT INTO t VALUES (42)', const []);
    await plain.close();
    expect(
      String.fromCharCodes(f.readAsBytesSync().take(15)),
      'SQLite format 3',
    );

    await run(f, "PRAGMA rekey = 'k2'", 'SELECT 1');
    expect(
      String.fromCharCodes(f.readAsBytesSync().take(15)),
      isNot('SQLite format 3'),
    );
    expect(await run(f, "PRAGMA key = 'k2'", 'SELECT x FROM t'), [42]);
  });

  test(
    'delete-all key rotation: new key opens, old key no longer does',
    () async {
      final f = File('${dir.path}/c.sqlite');
      await run(f, "PRAGMA key = 'old'", 'CREATE TABLE t(x)');
      final db = NativeDatabase(
        f,
        setup: (d) => d
          ..execute("PRAGMA key = 'old'")
          ..execute("PRAGMA rekey = 'new'"),
      );
      await db.ensureOpen(_User());
      await db.close();
      expect(await run(f, "PRAGMA key = 'new'", 'SELECT count(*) FROM t'), [0]);
      expect(
        run(f, "PRAGMA key = 'old'", 'SELECT count(*) FROM sqlite_master'),
        throwsA(anything),
      );
    },
  );
}

class _User extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;
  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
