import 'package:clutch/app/demo.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter_test/flutter_test.dart';

// The demo is the real app on sample data: real catalogue, real engine.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('demo boots on the shipped catalogue with a seeded wallet', () async {
    final repo = await demoRepository(now: DateTime(2026, 12, 11, 19, 40));
    expect(repo.isDemo, isTrue);
    expect(await repo.watchCards().first, hasLength(5));
    expect((await repo.catalogueInfo()).version, isNotEmpty);

    final ins = await repo.watchInsights(Period.year).first;
    expect(ins.spendPaise, greaterThan(0));
    expect(ins.byCategory.keys, contains(SpendCategory.dining));

    // A real recommendation from the real rules: a QR at a grocer can only go
    // to the UPI-linked RuPay card or the bank account.
    final r = await repo.recommend(
      Purchase(
        amountPaise: rupees(1200),
        merchant: const Merchant(
          name: 'Nilgiris',
          category: SpendCategory.grocery,
          mcc: '5411',
          upiId: 'nilgiris@ybl',
        ),
        channel: PayChannel.upiQr,
        at: DateTime(2026, 12, 11, 19, 40),
      ),
    );
    expect(['d-myzone', 'd-savings:upi'], contains(r.best.methodId));
  });

  test('spending adds up the same way however it is split', () async {
    final now = DateTime(2026, 12, 11, 19, 40);
    final repo = await demoRepository(now: now);
    final from = DateTime(2026, 6);
    final to = DateTime(2027);
    int sum(Iterable<int> v) => v.fold(0, (a, b) => a + b);
    final before = (await repo.watchSpends(from, to).first).totalPaise;

    // A refund comes off once; an EMI is a plan, not another payment.
    await repo.addTransaction(
      Transaction(
        id: 'r1',
        at: now.subtract(const Duration(days: 2)),
        amountPaise: rupees(500),
        merchant: 'Flipkart',
        category: SpendCategory.electronics,
        methodId: 'd-cashback',
        direction: TxnDirection.refund,
        source: TxnSource.manual,
      ),
    );
    final s = await repo.watchSpends(from, to).first;
    expect(s.emiMonthlyPaise, 458333);
    expect(s.totalPaise, before - rupees(500));
    expect(s.fixedPaise + s.variablePaise, s.totalPaise);
    expect(sum(s.byTag.values), s.totalPaise);
    expect(sum(s.byMethod.values), s.totalPaise);
    expect(sum(s.byCategory.values), s.totalPaise);
    for (final MapEntry(:key, :value) in s.byMethodCategory.entries) {
      expect(sum(value.values), s.byMethod[key], reason: key);
    }
  });
}
