import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

void main() {
  test('engine package loads', () {
    expect(formatRupees(rupees(1487)), '₹1,487');
  });
}
