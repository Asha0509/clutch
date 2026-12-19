// A bank account statement PDF: withdrawals become payments on the account,
// income doesn't count as spending, a card bill payment is a transfer.
import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/entry.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();
final _statement = File(
  '../packages/clutch_engine/test/fixtures/account_statement_kotak.txt',
).readAsStringSync();
final _now = DateTime(2026, 12, 9, 12);

class _Files extends AppEntry {
  @override
  Future<List<String>> pickPdfs() async => ['a'];
  @override
  Future<String> pdfText(String path, {String? password}) async => _statement;
  @override
  Future<void> deletePdf(String path) async {}
}

/// Opens only with the password "crn123".
class _Locked extends _Files {
  final tried = <String?>[];
  @override
  Future<String> pdfText(String path, {String? password}) async {
    tried.add(password);
    if (password != 'crn123') throw const FormatException('locked');
    return _statement;
  }
}

class _Two extends _Files {
  @override
  Future<List<String>> pickPdfs() async => ['a', 'b'];
}

void main() {
  test(
    'several statements of an account added without its number: no questions',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        entry: _Two(),
      );
      await repo.saveAccount(
        const BankAccount(id: 'k', bank: 'Kotak', label: 'Kotak 811'),
      );
      final done = await repo.pickStatements();
      expect(done.map((r) => r.problem), everyElement(isNull));
      expect(done.map((r) => r.accountId), everyElement('k'));
      await db.close();
    },
  );

  test(
    'an account statement password is asked once, then remembered',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      final files = _Locked();
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        entry: files,
      );
      await repo.saveAccount(
        const BankAccount(
          id: 'k',
          bank: 'Kotak',
          label: 'Kotak 811',
          accountLast4: '5678',
        ),
      );
      final first = (await repo.pickStatements()).single;
      expect(first.problem, StatementProblem.password);
      final opened = (await repo.answerStatement(
        first.id,
        password: 'crn123',
      )).single;
      expect(opened.problem, isNull);
      expect(opened.accountId, 'k');
      // Next month's statement opens by itself.
      files.tried.clear();
      final next = (await repo.pickStatements()).single;
      expect(next.problem, isNull);
      expect(files.tried, contains('crn123'));
      await db.close();
    },
  );

  test('an account statement imports into the account by its last 4', () async {
    final db = ClutchDb(NativeDatabase.memory());
    final repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      entry: _Files(),
    );
    await repo.saveAccount(
      const BankAccount(
        id: 'k',
        bank: 'Kotak',
        label: 'Kotak 811',
        accountLast4: '5678',
      ),
    );
    final r = (await repo.pickStatements()).single;
    expect(r.problem, isNull);
    expect(r.accountId, 'k');
    // 250 + 9 + 99 + 3,000 (bill) + 20 out, 120 refund in, 50 unclear (asked);
    // 2,000 income skipped.
    expect(r.added, 7);
    final all = await repo.watchTransactions(const TransactionQuery()).first;
    String method(int paise) =>
        all.firstWhere((t) => t.amountPaise == paise).methodId;
    expect(method(25000), 'k:upi');
    expect(method(9900), 'k:debit');
    expect(all.firstWhere((t) => t.amountPaise == 300000).excluded, isTrue);
    expect(all.any((t) => t.amountPaise == 200000), isFalse);
    // Importing the same statement again adds nothing.
    expect((await repo.pickStatements()).single.added, 0);
    await db.close();
  });

  test(
    'an account added without its number gets it from the statement',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        entry: _Files(),
      );
      await repo.saveAccount(
        const BankAccount(id: 'k', bank: 'Kotak', label: 'Kotak 811'),
      );
      final r = (await repo.pickStatements()).single;
      expect(r.problem, isNull);
      expect(r.accountId, 'k');
      expect(r.added, 7);
      expect((await repo.wallet()).accounts.single.accountLast4, '5678');
      await db.close();
    },
  );

  test('with no account at all, the statement adds it', () async {
    final db = ClutchDb(NativeDatabase.memory());
    final repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      entry: _Files(),
    );
    final r = (await repo.pickStatements()).single;
    expect(r.problem, isNull);
    expect(r.added, 7);
    final a = (await repo.wallet()).accounts.single;
    expect(
      (a.bank, a.accountLast4, r.accountId),
      ('Kotak Mahindra Bank', '5678', a.id),
    );
    await db.close();
  });

  test(
    'two accounts at that bank without numbers: it asks which one',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        entry: _Files(),
      );
      for (final id in ['k1', 'k2']) {
        await repo.saveAccount(
          BankAccount(id: id, bank: 'Kotak', label: 'Kotak $id'),
        );
      }
      final r = (await repo.pickStatements()).single;
      expect(r.problem, StatementProblem.whichCard);
      final answered = (await repo.answerStatementAccount(r.id, 'k2')).single;
      expect(answered.accountId, 'k2');
      expect(answered.added, 7);
      await db.close();
    },
  );
}
