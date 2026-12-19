import 'dart:convert';

import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

/// Every fixture file in test/fixtures/sms: real redacted samples per bank,
/// plus synthetic.txt. Messages without an `expect:` line must still parse.
void main() {
  final catalogue = Catalogue.fromJson(
    jsonDecode(File('test/fixtures/catalogue_example.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final files = Directory(
    'test/fixtures/sms',
  ).listSync().whereType<File>().where((f) => f.path.endsWith('.txt'));

  for (final f in files) {
    final blocks = f
        .readAsLinesSync()
        .where((l) => !l.startsWith('#'))
        .join('\n')
        .split(RegExp(r'^---$', multiLine: true));
    var parsed = 0, total = 0;
    for (final block in blocks) {
      final fields = <String, String>{};
      for (final l in block.split('\n')) {
        final i = l.indexOf(':');
        if (i > 0) fields[l.substring(0, i).trim()] = l.substring(i + 1).trim();
      }
      final body = fields['sms'];
      if (body == null) continue;
      final expectLine = fields['expect'];
      final r = parseSms(
        fields['from'] ?? '',
        body,
        DateTime.parse(fields['at'] ?? '2026-01-01T00:00'),
        templates: catalogue.smsTemplates,
      );
      if (expectLine != 'none') {
        total++;
        if (r != null) parsed++;
      }
      test('${f.uri.pathSegments.last}: $body', () {
        if (expectLine == 'none') return expect(r, isNull);
        expect(r, isNotNull, reason: 'unparsed');
        if (expectLine == null) return;
        for (final kv in expectLine.split('|')) {
          final [k, v] = kv.split('=').map((s) => s.trim()).toList();
          final actual = switch (k) {
            'kind' => r!.kind.name,
            'amount' => r!.amountPaise,
            'last4' => r!.last4,
            'merchant' => r!.merchant,
            'ref' => r!.refNo,
            'total' => r!.totalDuePaise,
            'min' => r!.minDuePaise,
            'due' => r!.dueDate?.toIso8601String().substring(0, 10),
            'template' => r!.templateId,
            'cadence' => r!.cadence?.name,
            'next' => r!.debitOn?.toIso8601String().substring(0, 10),
            _ => throw ArgumentError('unknown key $k'),
          };
          final want = switch (k) {
            'amount' || 'total' || 'min' => (double.parse(v) * 100).round(),
            _ => v,
          };
          expect(actual, want, reason: k);
        }
      });
    }
    test('${f.uri.pathSegments.last}: coverage', () {
      // SPEC §6: ≥95% of financial SMS parsed.
      // ignore: avoid_print
      print('${f.uri.pathSegments.last}: $parsed/$total parsed');
      expect(total == 0 ? 1.0 : parsed / total, greaterThanOrEqualTo(0.95));
    });
  }

  test('sender IDs: banks yes, phone numbers no', () {
    expect(smsSenderCode('VM-HDFCBK-S'), 'HDFCBK');
    expect(isFinancialSender('VM-HDFCBK-S'), isTrue);
    expect(isFinancialSender('+919812345678'), isFalse);
    expect(isFinancialSender('VM-SWIGGY'), isFalse);
    // Generic "bank-like" headers any business could register.
    expect(isFinancialSender('VM-SCAMBK'), isFalse);
    expect(isFinancialSender('JD-CARDSX'), isFalse);
    // Real codes from the team's phones.
    for (final s in [
      'VM-KOTAKB-S',
      'VM-HSBCIM-S',
      'VM-FEDONE-S',
      'AD-YESBNK-S',
      'AD-ICICIO-T',
    ]) {
      expect(isFinancialSender(s), isTrue, reason: s);
    }
    expect(bankForSender('FEDONE'), 'Federal Bank');
    // A bank's name somewhere inside another word doesn't make it a bank.
    for (final s in ['VM-REUNION', 'VM-CITIZN', 'VM-BOBBYS', 'VM-MYAXIS']) {
      expect(isFinancialSender(s), isFalse, reason: s);
    }
    for (final s in ['VM-CBSSBI', 'VM-CITIBK', 'VM-UNIONB', 'VM-BOBTXN']) {
      expect(isFinancialSender(s), isTrue, reason: s);
    }
    expect(bankForSender('HDFCBN'), 'HDFC Bank');
    expect(senderSpeaksFor('HDFCBN', 'HDFC Bank'), isTrue);
    expect(senderSpeaksFor('HDFCBN', 'Axis Bank'), isFalse);
  });

  test('redaction hides digits and VPA names', () {
    expect(
      redactSms('Rs 300 to raj.k@okaxis ref 6335'),
      'Rs XXX to ***@okaxis ref XXXX',
    );
  });

  test('merchant names: gateway prefixes and company suffixes go', () {
    expect(
      normaliseSmsMerchant('AMAZON PAY INDIA PVT', catalogue).name,
      'Amazon',
    );
    expect(normaliseSmsMerchant('PAYU*SWIGGY', catalogue).name, 'Swiggy');
    expect(normaliseSmsMerchant('chaiwala@okaxis', catalogue).name, 'Chaiwala');
  });

  test('midnight rollover: yesterday date at 00:01 anchors to 23:59', () {
    final r = parseSms(
      'VM-HDFCBK-S',
      'Rs.560.00 spent on card XX1111 at SWIGGY on 11-12-26.',
      DateTime(2026, 12, 12, 0, 1),
    );
    expect(r, isNotNull);
    expect(r!.at, DateTime(2026, 12, 11, 23, 59));
  });

  test(
    'an absurd amount or line in a statement is skipped, the rest is read',
    () {
      final s = parseStatementText(
        '05/12/2026  SHOP  ${'9' * 400}.00\n05/12/2026  ${'x ' * 5000} 1.00\n05/12/2026  SWIGGY  250.00',
        now: DateTime(2026, 12, 11),
      );
      expect(s.lines.single.amountPaise, 25000);
    },
  );

  group('0.2.1 formats', () {
    final at = DateTime(2026, 12, 8);
    test('SBI UPI: "debited by 250.0 ... trf to"', () {
      final p = parseSms(
        'AD-SBIUPI-S',
        'Dear UPI user A/C X1234 debited by 250.0 on date 06Dec26 trf to SHOP NAME Refno 634512345678. If not u? call 1800111109. -SBI',
        at,
      )!;
      expect(p.kind, SmsKind.upiDebit);
      expect(p.amountPaise, 25000);
      expect(p.merchant, 'SHOP NAME');
    });
    test('a refund only counts when the money arrives', () {
      expect(
        parseSms(
          'VM-HDFCBK-S',
          'Refund of Rs.500.00 initiated by AMAZON will be credited to your HDFC Bank Card x1234 in 5-7 days',
          at,
        ),
        isNull,
      );
      expect(
        parseSms(
          'VM-HDFCBK-S',
          'Rs.500.00 refund credited to your HDFC Bank Card x1234 from AMAZON on 08-12-26',
          at,
        )!.kind,
        SmsKind.cardRefund,
      );
      expect(
        parseSms(
          'VM-HDFCBK-S',
          'Rs.500.00 refund credited to your HDFC Bank Card x1234 from AMAZON on 08-12-26',
          at,
        )!.merchant,
        'AMAZON',
      );
    });
  });

  group('bank account statements (made-up text in the Kotak layout)', () {
    final text = File(
      'test/fixtures/account_statement_kotak.txt',
    ).readAsStringSync();
    for (final collapse in [false, true]) {
      test(
        collapse ? 'with single spaces, as the phone reads it' : 'as laid out',
        () {
          final s = parseAccountStatementText(
            collapse ? text.replaceAll(RegExp(r'[ \t]+'), ' ') : text,
            now: DateTime(2026, 12, 9),
          )!;
          expect(s.accountLast4, '5678');
          expect(s.bank, 'Kotak Mahindra Bank');
          // Row 7's balance doesn't follow from row 6: flagged, not guessed.
          // Row 8 follows from row 7's balance, so it is read.
          expect(
            [
              for (final l in s.lines)
                (l.amountPaise, l.directionKnown ? l.isCredit : null),
            ],
            [
              (25000, false),
              (900, false),
              (200000, true),
              (9900, false),
              (300000, false),
              (12000, true),
              (5000, null),
              (2000, false),
            ],
          );
          expect(s.lines[0].payee, 'FRESH MART');
          expect(s.lines[1].payee, 'Google Play');
          expect(s.lines[3].byDebitCard, isTrue);
          expect(s.lines[3].payee, 'GOOGLE CLOUD');
          AccountStatementLine row(String d) => AccountStatementLine(
            at: DateTime(2026),
            description: d,
            amountPaise: 100,
            isCredit: false,
          );
          expect(row('UPI/Google').payee, 'Google');
          expect(
            row('CHRG:SMS ALERT FEE FOR THE MONTH OF OCT26').payee,
            'Bank charges',
          );
          expect(s.lines[0].byUpi, isTrue);
          expect(s.lines[0].at, DateTime(2026, 11, 3));
        },
      );
    }
    test('a card statement is not read as an account statement', () {
      expect(
        parseAccountStatementText(
          'Card No: 4321 XXXX XXXX 1111\nStatement Date : 10/12/2026\n05/12/2026  SWIGGY  250.00',
          now: DateTime(2026, 12, 9),
        ),
        isNull,
      );
    });
  });

  test('card statement credits: Cr, Cr., a minus or brackets', () {
    final s = parseStatementText(
      [
        'Card No: 4321 XXXX XXXX 1111',
        '01/12/2026  SWIGGY  250.00',
        '02/12/2026  AMAZON REFUND  150.00 Cr',
        '03/12/2026  UPI PAYMENT  5,000.00 Cr.',
        '04/12/2026  REVERSAL FLIPKART  -99.00',
        '05/12/2026  CASHBACK  10.00-',
        '06/12/2026  BBPS PAYMENT  (2,000.00)',
        '07/12/2026  ZOMATO  320.00 Dr',
      ].join('\n'),
      now: DateTime(2026, 12, 9),
    );
    expect(
      [for (final l in s.lines) (l.amountPaise, l.isCredit)],
      [
        (25000, false),
        (15000, true),
        (500000, true),
        (9900, true),
        (1000, true),
        (200000, true),
        (32000, false),
      ],
    );
  });

  group('credit limit', () {
    final at = DateTime(2026, 12, 9);
    test('available limit from a card spend SMS', () {
      final p = parseSms(
        'VM-HDFCBK-S',
        'Rs.1,250.00 spent on HDFC Bank Card XX1111 at AMAZON on 08-12-26. Avl Lmt: Rs 48,750.00',
        at,
      )!;
      expect(p.kind, SmsKind.cardSpend);
      expect(p.availableLimitPaise, 4875000);
    });
    test('a bank balance is never read as a limit', () {
      final p = parseSms(
        'VM-KOTAKB-S',
        'Sent Rs.500.00 from Kotak Bank AC X5678 to ravi@okaxis on 08-12-26. Avl Bal Rs 12,000',
        at,
      )!;
      expect(p.availableLimitPaise, isNull);
    });
    test('statement: total credit limit, not the available or cash limit', () {
      final s = parseStatementText(
        [
          'Available Credit Limit: 1,50,000.00',
          'Cash Limit: 40,000.00',
          'Credit Limit: 2,00,000.00',
        ].join('\n'),
        now: at,
      );
      expect(s.creditLimitPaise, 20000000);
    });
  });

  test(
    'Kotak League card statement (layout from a real one, values made up)',
    () {
      final s = parseStatementText(
        File(
          'test/fixtures/card_statement_kotak_league.txt',
        ).readAsStringSync(),
        now: DateTime(2026, 12, 10),
      );
      expect(s.last4, '1111');
      expect(s.statementDate, DateTime(2026, 11, 25));
      expect(s.dueDate, DateTime(2026, 12, 13));
      expect(s.totalDuePaise, 500000);
      expect(s.minDuePaise, 25000);
      expect(s.creditLimitPaise, 10000000);
      expect(s.pointsBalance, 1250);
      expect(
        [
          for (final l in s.lines)
            (l.description, l.amountPaise, l.isCredit, l.isPayment),
        ],
        [
          ('DP0000000AB000CD00XY', 1200000, true, true),
          ('K39 TEST CAFE Restaurants', 25000, false, false),
          ('L and T METRO RAIL 356 Transport & Freight', 170000, false, false),
          ('TEST FASHION Apparels', 285000, false, false),
          ('TEST GROCER Grocery', 20000, false, false),
        ],
      );
      // Purchases add up to the statement's own total.
      expect(
        s.lines.where((l) => !l.isCredit).fold(0, (a, l) => a + l.amountPaise),
        s.totalDuePaise,
      );
    },
  );
}
