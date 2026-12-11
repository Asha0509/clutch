import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();

void main() {
  test(
    'coach tips from saved payments; "not useful" stops the category',
    () async {
      final db = ClutchDb(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => DateTime(2026, 12, 11),
      );
      expect((await repo.coachTips()).monthsLearned, 0);
      for (final (i, r) in [4000, 4000, 7000].indexed) {
        await repo.addTransaction(
          Transaction(
            id: 'd$i',
            at: DateTime(2026, 9 + i, 2),
            amountPaise: r * 100,
            merchant: 'Swiggy',
            category: SpendCategory.dining,
            methodId: 'm',
          ),
        );
      }
      final tip = (await repo.coachTips()).tips.single;
      expect(tip.savePerYearPaise, 3600000);
      await repo.answerCoachTip(tip.id, useful: false);
      expect((await repo.coachTips()).tips, isEmpty);
    },
  );
}
