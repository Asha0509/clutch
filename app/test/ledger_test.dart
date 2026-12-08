import 'dart:io';

import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();
final _now = DateTime(2026, 12, 11, 19, 40);

const _cashback = UserCard(
  id: 'cb',
  catalogueCardId: 'testbank-cashback',
  bank: 'Testbank',
  name: 'Cashback',
  last4: '1111',
  network: CardNetwork.visa,
  billingDay: 10,
  dueDay: 30,
  anniversaryMonth: 3,
);

Transaction _t(
  String id,
  int rupeesAmount,
  String merchant,
  DateTime at, {
  SpendCategory category = SpendCategory.electronics,
  TxnDirection direction = TxnDirection.spend,
  String? mcc,
}) => Transaction(
  id: id,
  at: at,
  amountPaise: rupees(rupeesAmount),
  merchant: merchant,
  category: category,
  methodId: 'cb',
  direction: direction,
  source: TxnSource.sms,
  last4: '1111',
  mcc: mcc,
);

void main() {
  late ClutchDb db;
  late RealClutchRepository repo;

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
    );
    await repo.saveCard(_cashback);
  });
  tearDown(() => db.close());

  test(
    'manual and SMS transactions: rewards estimated under the card rules',
    () async {
      // Amazon is a 5% partner on Testbank Cashback: ₹2,400 → ₹120.
      await repo.addTransaction(
        _t('a', 2400, 'Amazon', DateTime(2026, 12, 11, 9)),
      );
      final txns = await repo.watchTransactions(const TransactionQuery()).first;
      expect(txns.single.rewardsPaise, rupees(120));
      expect(txns.single.source, TxnSource.sms);
    },
  );

  test('filters: card, category, amount, text, excluded', () async {
    await repo.addTransaction(_t('a', 2400, 'Amazon', DateTime(2026, 12, 1)));
    await repo.addTransaction(
      _t(
        'b',
        300,
        'Corner Cafe',
        DateTime(2026, 12, 2),
        category: SpendCategory.dining,
      ),
    );
    Future<List<String>> ids(TransactionQuery q) async =>
        (await repo.watchTransactions(q).first).map((t) => t.id).toList();
    expect(
      await ids(const TransactionQuery(categories: [SpendCategory.dining])),
      ['b'],
    );
    expect(await ids(TransactionQuery(minPaise: rupees(1000))), ['a']);
    expect(await ids(const TransactionQuery(text: 'cafe')), ['b']);
    final b =
        (await repo
                .watchTransactions(const TransactionQuery(text: 'cafe'))
                .first)
            .single;
    await repo.updateTransaction(
      Transaction(
        id: b.id,
        at: b.at,
        amountPaise: b.amountPaise,
        merchant: b.merchant,
        category: b.category,
        methodId: b.methodId,
        excluded: true,
      ),
    );
    expect(await ids(const TransactionQuery(includeExcluded: false)), ['a']);
  });

  test('a category edit teaches the categoriser for that merchant', () async {
    await repo.addTransaction(
      _t(
        'b',
        300,
        'Corner Cafe',
        DateTime(2026, 12, 2),
        category: SpendCategory.other,
      ),
    );
    final t =
        (await repo.watchTransactions(const TransactionQuery()).first).single;
    await repo.updateTransaction(
      Transaction(
        id: t.id,
        at: t.at,
        amountPaise: t.amountPaise,
        merchant: t.merchant,
        category: SpendCategory.dining,
        methodId: t.methodId,
      ),
    );
    final m = await repo.resolveScan('upi://pay?pa=x@ybl&pn=Corner%20Cafe');
    expect(m.category, SpendCategory.dining);
  });

  test('split into parts that add up; delete', () async {
    await repo.addTransaction(_t('a', 2400, 'Amazon', DateTime(2026, 12, 1)));
    await expectLater(
      repo.splitTransaction('a', [rupees(1000), rupees(1000)]),
      throwsArgumentError,
    );
    await repo.splitTransaction('a', [rupees(1400), rupees(1000)]);
    final parts = await repo.watchTransactions(const TransactionQuery()).first;
    expect(parts.map((p) => p.amountPaise).toSet(), {
      rupees(1400),
      rupees(1000),
    });
    expect(parts.every((p) => p.splitOfId == 'a'), isTrue);
    await repo.deleteTransaction(parts.first.id);
    expect(
      await repo.watchTransactions(const TransactionQuery()).first,
      hasLength(1),
    );
  });

  test(
    'spends: totals net of refunds, top merchants, cash, subscriptions',
    () async {
      for (final (id, amount, merchant, day) in [
        ('n1', 649, 'Netflix', DateTime(2026, 10, 7)),
        ('n2', 649, 'Netflix', DateTime(2026, 11, 7)),
        ('n3', 649, 'Netflix', DateTime(2026, 12, 7)),
        ('a', 5000, 'Amazon', DateTime(2026, 12, 3)),
      ]) {
        await repo.addTransaction(_t(id, amount, merchant, day));
      }
      await repo.addTransaction(
        _t(
          'r',
          1000,
          'Amazon',
          DateTime(2026, 12, 5),
          direction: TxnDirection.refund,
        ),
      );
      await repo.addTransaction(
        _t('atm', 2000, 'ATM', DateTime(2026, 12, 6), mcc: '6011'),
      );
      final s = await repo
          .watchSpends(DateTime(2026, 12), DateTime(2027))
          .first;
      // Dec: 649 + 5,000 + 2,000 spends − 1,000 refund = ₹6,649.
      expect(s.totalPaise, rupees(6649));
      expect(s.refundsPaise, rupees(1000));
      expect(s.cashWithdrawalsPaise, rupees(2000));
      expect(s.topMerchants.first.merchant, 'Amazon');
      expect(s.byMethod, {'Testbank Cashback': rupees(6649)});
      expect(s.subscriptionsYearlyPaise, rupees(649 * 12));
      final subs = await repo.watchSubscriptions().first;
      expect(subs.single.merchant, 'Netflix');
    },
  );

  test('card detail: cycle spend, due from tracked spend, fee date', () async {
    await repo.addTransaction(
      _t('last', 3000, 'Amazon', DateTime(2026, 12, 5)),
    ); // previous cycle
    await repo.addTransaction(
      _t('this', 1200, 'Amazon', DateTime(2026, 12, 11, 9)),
    ); // this cycle
    final d = await repo.watchCardDetail('cb').first;
    expect(d.cycleStart, DateTime(2026, 12, 11));
    expect(d.spentThisCyclePaise, rupees(1200));
    // The last closed cycle (11 Nov – 10 Dec) is due on 30 Dec: ₹3,000 tracked.
    expect(d.nextDueDate, DateTime(2026, 12, 30));
    expect(d.duePaise, rupees(3000));
    expect(d.feeDueOn, DateTime(2027, 3));
    expect(d.annualFeePaise, rupees(1000));
  });

  test(
    'benefits: check-ins count this quarter; claim soon near reset',
    () async {
      // 11 Dec: the quarter resets 31 Dec, so 2 unused visits are "claim soon".
      var b = (await repo.watchCardDetail('cb').first).benefits.single;
      expect((b.id, b.remaining, b.claimSoon), ('cb:lounge', 2, true));
      expect(b.resetsOn, DateTime(2026, 12, 31));
      await repo.logBenefitUse('cb:lounge');
      await repo.logBenefitUse('cb:lounge');
      b = (await repo.watchCardDetail('cb').first).benefits.single;
      expect((b.used, b.remaining, b.claimSoon), (2, 0, false));
    },
  );

  test(
    'insights: offers ranked by your spend there; announced change',
    () async {
      await repo.addTransaction(_t('c', 18000, 'Croma', DateTime(2026, 12, 1)));
      final f = await repo.watchInsightsFeed().first;
      expect(f.offers.first.merchant, 'Croma');
      expect(f.offers.first.yourSpendPaise, rupees(18000));
      expect(f.changes.map((c) => c.id), contains('testbank-cashback-2027-01'));
    },
  );

  test('PIN: 4–6 digits, checked, removable', () async {
    expect(await repo.hasPin(), isFalse);
    await expectLater(repo.setPin('12a4'), throwsArgumentError);
    await repo.setPin('2580');
    expect(await repo.hasPin(), isTrue);
    expect(await repo.unlockWithPin('2580'), isTrue);
    expect(await repo.unlockWithPin('0000'), isFalse);
    await repo.setPin(null);
    expect(await repo.hasPin(), isFalse);
  });

  test(
    'data sources: SMS not connected yet, counts and catalogue version',
    () async {
      await repo.addTransaction(_t('a', 2400, 'Amazon', DateTime(2026, 12, 1)));
      final ds = await repo.watchDataSources().first;
      expect(ds.sms, SmsAccess.notAsked);
      expect(ds.importedCount, 1);
      expect(ds.catalogueVersion, '2026.12.01-1');
    },
  );

  test(
    'subscriptions entered by hand: listed, rolled forward, removable',
    () async {
      await repo.addSubscription(
        Subscription(
          id: 'manual-gym',
          merchant: 'Cult.fit',
          amountPaise: rupees(999),
          cadence: Cadence.monthly,
          nextChargeOn: DateTime(2026, 11, 5), // already past on 11 Dec
          methodId: 'cb',
          category: SpendCategory.other,
        ),
      );
      var subs = await repo.watchSubscriptions().first;
      final gym = subs.singleWhere((s) => s.id == 'manual-gym');
      expect(gym.nextChargeOn, DateTime(2027, 1, 5));
      expect(gym.yearlyCostPaise, rupees(999) * 12);

      await repo.removeSubscription('manual-gym');
      subs = await repo.watchSubscriptions().first;
      expect(subs.where((s) => s.id == 'manual-gym'), isEmpty);
    },
  );

  test(
    'transaction text search matches card label; spends computes prior period',
    () async {
      await repo.addTransaction(
        _t('prev', 1500, 'Amazon', DateTime(2026, 11, 15)),
      );
      await repo.addTransaction(
        _t('curr', 2400, 'Amazon', DateTime(2026, 12, 5)),
      );
      final byCard = await repo
          .watchTransactions(const TransactionQuery(text: 'Cashback'))
          .first;
      expect(byCard, hasLength(2));

      final spends = await repo
          .watchSpends(DateTime(2026, 12, 1), DateTime(2026, 12, 31))
          .first;
      expect(spends.totalPaise, rupees(2400));
      expect(spends.previousPeriodSpendPaise, rupees(1500));
    },
  );
}
