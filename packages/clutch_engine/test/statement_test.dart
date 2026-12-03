import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

// CONSTRUCTED statement text in the layout Indian card statements commonly
// use (summary box + transaction table). Replace with redacted real ones.
const _text = '''
Credit Card Statement
Card No: 4321 XXXX XXXX 1234
Statement Date : 18/11/2026
Payment Due Date : 08/12/2026
Total Amount Due : Rs. 12,480.50
Minimum Amount Due : Rs. 630.00
Reward Points Summary  Opening Balance 2,000  Earned 480  Closing Balance 2,480

Domestic Transactions
Date        Transaction Details              Amount (in Rs.)
19/10/2026  SWIGGY BANGALORE                 349.00
02/11/2026  AMAZON PAY INDIA PVT LTD         11,999.00
05/11/2026  PAYMENT RECEIVED - THANK YOU     8,000.00 Cr
12 Nov 26   UBER INDIA                       132.50
''';

void main() {
  final s = parseStatementText(_text, now: DateTime(2026, 12, 3));

  test('summary box', () {
    expect(s.last4, '1234');
    expect(s.statementDate, DateTime(2026, 11, 18, 0, 0));
    expect(s.dueDate, DateTime(2026, 12, 8));
    expect(s.totalDuePaise, 1248050);
    expect(s.minDuePaise, 63000);
    expect(s.pointsBalance, 2480);
  });

  test('transaction lines, credits flagged', () {
    expect(s.lines.map((l) => l.description), [
      'SWIGGY BANGALORE',
      'AMAZON PAY INDIA PVT LTD',
      'PAYMENT RECEIVED - THANK YOU',
      'UBER INDIA',
    ]);
    expect(s.lines[1].amountPaise, 1199900);
    expect(s.lines[2].isCredit, isTrue);
    expect(s.lines[3].at, DateTime(2026, 11, 12));
  });

  test('missing fields stay null', () {
    final e = parseStatementText('nothing here', now: DateTime(2026, 12, 3));
    expect([e.totalDuePaise, e.dueDate, e.last4], [null, null, null]);
    expect(e.lines, isEmpty);
  });
}
