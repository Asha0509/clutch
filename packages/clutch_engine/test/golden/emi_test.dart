import 'package:clutch_contract/clutch_contract.dart';
import 'package:test/test.dart';

void main() {
  // ₹60,000 phone, 12 × ₹5,500 + ₹235 fee = ₹66,235, so ₹6,235 extra.
  final emi = Emi(
    id: 'e',
    name: 'Phone',
    instalmentPaise: rupees(5500),
    instalments: 12,
    firstDueOn: DateTime(2026, 8, 31),
    pricePaise: rupees(60000),
    feesPaise: rupees(235),
  );

  test('what it costs in all', () {
    expect(emi.totalPaise, rupees(66235));
    expect(emi.extraCostPaise, rupees(6235));
  });

  test('due dates stay on the last day in short months', () {
    expect(emi.dueOn(1), DateTime(2026, 9, 30));
    expect(emi.dueOn(6), DateTime(2027, 2, 28));
    expect(emi.endsOn, DateTime(2027, 7, 31));
  });

  test('on 8 December four are paid and eight (₹44,000) are left', () {
    final now = DateTime(2026, 12, 8);
    expect(emi.paidBy(now), 4); // Aug, Sep, Oct, Nov
    expect(emi.leftToPayPaise(now), rupees(44000));
    expect(emi.nextDueOn(now), DateTime(2026, 12, 31));
    expect(emi.isOver(DateTime(2027, 8, 1)), isTrue);
  });
}
