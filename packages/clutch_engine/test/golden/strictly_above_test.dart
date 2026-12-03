import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

// SBI Card MITC: "1% of the transaction amount ... on every wallet load
// transaction exceeding Rs.1000".
void main() {
  Surcharge wallet({bool strict = true}) => Surcharge.fromJson({
    'mccs': ['6540'],
    'pct': 1,
    'min_txn_inr': 1000,
    'strictly_above': strict,
    'label': '1% fee on wallet loads above ₹1,000',
  });

  test('exactly ₹1,000: no fee when the bank says "exceeding"', () {
    expect(surchargeFee(wallet(), rupees(1000)), 0);
  });

  test('₹1,000.01 and up: 1%', () {
    expect(surchargeFee(wallet(), rupees(1000) + 1), 1000); // ₹10.00
    expect(surchargeFee(wallet(), rupees(2000)), rupees(20));
  });

  test('without the flag, exactly ₹1,000 is charged (at or above)', () {
    expect(surchargeFee(wallet(strict: false), rupees(1000)), rupees(10));
  });
}
