import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

final now = DateTime(2026, 12, 11);

Transaction t(
  String merchant,
  int rupeesAmount,
  DateTime at, {
  String m = 'c1',
}) => Transaction(
  id: '$merchant-$at',
  at: at,
  amountPaise: rupees(rupeesAmount),
  merchant: merchant,
  category: SpendCategory.entertainment,
  methodId: m,
);

void main() {
  test('monthly Netflix on the same card: next charge one month on', () {
    final subs = detectSubscriptions([
      t('Netflix', 649, DateTime(2026, 9, 7)),
      t('Netflix', 649, DateTime(2026, 10, 7)),
      t('Netflix', 649, DateTime(2026, 11, 7)),
    ], now);
    expect(subs.single.merchant, 'Netflix');
    expect(subs.single.cadence, Cadence.monthly);
    expect(subs.single.nextChargeOn, DateTime(2026, 12, 7));
    expect(subs.single.yearlyCostPaise, rupees(649 * 12));
  });

  test('a price rise within 15% still counts; groceries at random do not', () {
    final subs = detectSubscriptions([
      t('Spotify', 119, DateTime(2026, 10, 1)),
      t('Spotify', 129, DateTime(2026, 11, 1)),
      t('BigBasket', 2300, DateTime(2026, 10, 3)),
      t('BigBasket', 870, DateTime(2026, 10, 19)),
      t('BigBasket', 3100, DateTime(2026, 11, 2)),
    ], now);
    expect(subs.map((s) => s.merchant), ['Spotify']);
  });

  test('yearly Prime; a stopped subscription is dropped', () {
    final subs = detectSubscriptions([
      t('Amazon Prime', 1499, DateTime(2025, 4, 30)),
      t('Amazon Prime', 1499, DateTime(2026, 4, 30)),
      t('Hotstar', 299, DateTime(2026, 5, 1)),
      t('Hotstar', 299, DateTime(2026, 6, 1)), // nothing since June
    ], now);
    expect(subs.single.merchant, 'Amazon Prime');
    expect(subs.single.cadence, Cadence.yearly);
  });

  test('refunds and excluded spends are ignored', () {
    final subs = detectSubscriptions([
      t('Gym', 1500, DateTime(2026, 10, 10)),
      Transaction(
        id: 'r',
        at: DateTime(2026, 11, 10),
        amountPaise: rupees(1500),
        merchant: 'Gym',
        category: SpendCategory.entertainment,
        methodId: 'c1',
        direction: TxnDirection.refund,
      ),
    ], now);
    expect(subs, isEmpty);
  });
}
