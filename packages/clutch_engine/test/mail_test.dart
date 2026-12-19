import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

List<(String, String)> h(String auth, String from) => [
  ('Authentication-Results', auth),
  ('From', from),
];

void main() {
  const pass =
      'mx.google.com; dkim=pass header.i=@hdfcbank.net; spf=pass; dmarc=pass (p=REJECT) header.from=hdfcbank.net';

  test('a bank email that passed Gmail\'s DMARC check reads as that bank', () {
    expect(mailSender(h(pass, 'HDFC Bank <alerts@hdfcbank.net>')), 'ML-HDFCBK');
    expect(smsSenderCode('ML-HDFCBK'), 'HDFCBK');
    expect(isFinancialSender('ML-HDFCBK'), isTrue);
  });

  test('a subdomain of a bank domain counts', () {
    expect(
      mailSender(
        h(
          'mx.google.com; dmarc=pass header.from=alerts.kotak.bank.in',
          'x@alerts.kotak.bank.in',
        ),
      ),
      'ML-KOTAKB',
    );
  });

  test('forged or unknown mail is ignored', () {
    // DMARC failed.
    expect(
      mailSender(
        h(
          'mx.google.com; dmarc=fail header.from=hdfcbank.net',
          'alerts@hdfcbank.net',
        ),
      ),
      isNull,
    );
    // Not Gmail's own result line on top.
    expect(mailSender(h('evil.example; $pass', 'alerts@hdfcbank.net')), isNull);
    // A fake pass line lower down doesn't count.
    expect(
      mailSender([
        (
          'Authentication-Results',
          'mx.google.com; dmarc=fail header.from=hdfcbank.net',
        ),
        ('Authentication-Results', pass),
        ('From', 'alerts@hdfcbank.net'),
      ]),
      isNull,
    );
    // From doesn't match the domain that passed.
    expect(mailSender(h(pass, 'alerts@hdfcbank.net.evil.in')), isNull);
    // A look-alike domain that passes its own DMARC.
    expect(
      mailSender(
        h(
          'mx.google.com; dmarc=pass header.from=hdfcbank-alerts.net',
          'a@hdfcbank-alerts.net',
        ),
      ),
      isNull,
    );
    expect(mailSender([('From', 'alerts@hdfcbank.net')]), isNull);
  });

  test('HTML becomes one line of text', () {
    expect(
      mailText(
        '<html><head><style>p{x}</style></head><body><p>Rs.&nbsp;250.00 is debited</p>'
        '<table><tr><td>Card&#160;ending</td><td>1234</td></tr></table>&amp; more</body></html>',
      ),
      'Rs. 250.00 is debited Card ending 1234 & more',
    );
  });

  test(
    'query covers the bank domains, first 180 days then since last sync',
    () {
      expect(gmailQuery(), contains('newer_than:180d'));
      expect(gmailQuery(), contains('hdfcbank.net'));
      expect(
        gmailQuery(since: DateTime.utc(2026, 12, 1)),
        contains(
          'after:${DateTime.utc(2026, 12, 1).millisecondsSinceEpoch ~/ 1000}',
        ),
      );
    },
  );

  test('email alert text goes through the SMS templates', () {
    ParsedSms? read(String t) =>
        parseSms('ML-HDFCBK', mailText(t), DateTime(2026, 12, 8, 10, 16));
    final hdfc = read(
      'Dear Customer, Rs.250.00 has been debited from your HDFC Bank Credit Card ending 1234 towards AMAZON on 08 Dec, 2026 at 10:15:22.',
    )!;
    expect(
      (hdfc.kind, hdfc.amountPaise, hdfc.last4, hdfc.merchant),
      (SmsKind.cardSpend, 25000, '1234', 'AMAZON'),
    );
    final icici = read(
      '<p>Dear Customer, INR 1,299.00 spent on your ICICI Bank Credit Card XX4321 on 08-Dec-26 at FLIPKART.</p><p>Avl Limit: INR 50,000.00</p>',
    )!;
    expect(
      (icici.kind, icici.amountPaise, icici.last4),
      (SmsKind.cardSpend, 129900, '4321'),
    );
    final upi = read(
      'Rs.420.00 debited from your Kotak Bank a/c XX5678 to VPA shop@okaxis on 08-12-26. UPI Ref 634512345678.',
    )!;
    expect((upi.kind, upi.amountPaise), (SmsKind.upiDebit, 42000));
  });

  test('SBI, Federal, Standard Chartered and IDBI mail is read', () {
    for (final (d, code) in [
      ('alerts.sbi.co.in', 'ML-SBIINB'),
      ('federalbank.co.in', 'ML-FEDBNK'),
      ('sc.com', 'ML-SCBANK'),
      ('idbibank.in', 'ML-IDBIBK'),
    ]) {
      expect(
        mailSender(h('mx.google.com; dmarc=pass header.from=$d', 'a@$d')),
        code,
      );
    }
  });

  test('the Gmail check sees bank-like domains only, never addresses', () {
    expect(mailProbe(h(pass, 'HDFC Bank <alerts@hdfcbank.net>')), (
      domain: 'hdfcbank.net',
      pass: true,
      read: true,
    ));
    // A bank we don't read yet still shows up, so we can add it.
    expect(
      mailProbe(
        h('mx.google.com; dmarc=pass header.from=rblbank.com', 'x@rblbank.com'),
      ),
      (domain: 'rblbank.com', pass: true, read: false),
    );
    // A known bank whose mail fails the check.
    expect(
      mailProbe(
        h('mx.google.com; dmarc=fail header.from=kotak.com', 'x@kotak.com'),
      ),
      (domain: 'kotak.com', pass: false, read: false),
    );
    expect(mailProbe(h(pass, 'Amazon <order@amazon.in>')), isNull);
  });

  test('a declined payment is not kept as unparsed', () {
    expect(
      looksTransactional(
        'Card transaction- declined. The Kotak Bank Debit Card XX1234 '
        'transaction of Rs. 4200.00 at OPENAI is declined',
      ),
      isFalse,
    );
    expect(looksTransactional('Rs.250 debited from A/c XX1234'), isTrue);
  });
}
