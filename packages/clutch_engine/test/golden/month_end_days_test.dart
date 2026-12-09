// Billing or due day 29, 30 or 31: short months use their last day, and
// cycles follow each other with no gap or overlap.
import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

void main() {
  test('billing day 31 closes on the last day of short months', () {
    expect(statementDate(2027, 2, 31), DateTime(2027, 2, 28));
    expect(statementDate(2028, 2, 31), DateTime(2028, 2, 29));
    expect(statementDate(2027, 4, 31), DateTime(2027, 4, 30));
    expect(statementDate(2027, 13, 31), DateTime(2028, 1, 31));
  });

  test('cycles with billing day 31 cover every day once', () {
    final feb = statementCycle(DateTime(2027, 2, 10), 31);
    expect((feb.start, feb.end), (DateTime(2027, 2), DateTime(2027, 3)));
    final mar = statementCycle(DateTime(2027, 3, 1), 31);
    expect((mar.start, mar.end), (DateTime(2027, 3), DateTime(2027, 4)));
  });

  test('billing day 30 across February', () {
    final feb = statementCycle(DateTime(2027, 2, 28), 30);
    expect((feb.start, feb.end), (DateTime(2027, 1, 31), DateTime(2027, 3)));
    final mar = statementCycle(DateTime(2027, 3, 1), 30);
    expect((mar.start, mar.end), (DateTime(2027, 3), DateTime(2027, 3, 31)));
  });
}
