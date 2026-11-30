import 'package:clutch_contract/clutch_contract.dart';
import 'package:test/test.dart';

void main() {
  test('Indian grouping', () {
    expect(formatRupees(0), '₹0');
    expect(formatRupees(rupees(640)), '₹640');
    expect(formatRupees(rupees(1487)), '₹1,487');
    expect(formatRupees(rupees(124999)), '₹1,24,999');
    expect(formatRupees(rupees(12345678)), '₹1,23,45,678');
    expect(formatRupees(12499950, showPaise: true), '₹1,24,999.50');
    expect(formatRupees(-rupees(640)), '−₹640');
    expect(formatRupees(rupees(125), signed: true), '+₹125');
  });
}
