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

void main() {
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

  test('with no matching account, it asks which one', () async {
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
    expect(r.problem, StatementProblem.whichCard);
    final answered = (await repo.answerStatementAccount(r.id, 'k')).single;
    expect(answered.accountId, 'k');
    expect(answered.added, 7);
    await db.close();
  });
}
