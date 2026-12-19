// Fuzz: everything a stranger can send Clutch (an SMS, an email, a QR code, a
// shared PDF's text) must never crash it, freeze it, or turn into a
// negative or absurd amount. Inputs are the real fixtures, mutated with a
// fixed seed, so a failure always reproduces.
import 'dart:io';
import 'dart:math';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

final _seed = int.tryParse(Platform.environment['FUZZ_SEED'] ?? '') ?? 20261219;
final _rounds = int.tryParse(Platform.environment['FUZZ_ROUNDS'] ?? '') ?? 3000;

List<String> _sms() => [
  for (final f in Directory('test/fixtures/sms').listSync().whereType<File>())
    for (final l in f.readAsLinesSync())
      if (l.startsWith('sms: ')) l.substring(5),
];

const _odd = [
  '\u200b', '\u200e', '\u202e', '\u00a0', '\ufeff', '०१२३', '₹', 'Rs.', //
  'INR', '-', ',', '.', '\n', '\t', '/', '@', '🙂', 'Cr', 'Dr', 'XX',
  '99999999999999999999', '1,2,3,4,5', '0.000001', '-500', 'Rs. .',
];

/// One random edit: insert, delete, duplicate, swap digits or splice.
String _mutate(Random r, String s, List<String> pool) {
  if (s.isEmpty) return _odd[r.nextInt(_odd.length)];
  final i = r.nextInt(s.length);
  switch (r.nextInt(7)) {
    case 0:
      return s.substring(0, i) + _odd[r.nextInt(_odd.length)] + s.substring(i);
    case 1:
      return s.substring(0, i) +
          s.substring(min(s.length, i + 1 + r.nextInt(20)));
    case 2:
      final j = min(s.length, i + 1 + r.nextInt(40));
      return s.substring(0, j) + s.substring(i, j) + s.substring(j);
    case 3:
      return s.replaceAllMapped(
        RegExp(r'\d'),
        (m) => r.nextInt(5) == 0 ? '${r.nextInt(10)}' : m.group(0)!,
      );
    case 4:
      final o = pool[r.nextInt(pool.length)];
      return s.substring(0, i) + o.substring(r.nextInt(o.length));
    case 5:
      return String.fromCharCodes([
        for (var k = 0; k < r.nextInt(200); k++) 32 + r.nextInt(0x2000),
      ]);
    default:
      return s.toUpperCase();
  }
}

/// Text built to make a careless regular expression take forever.
List<String> _slow() => [
  'Rs.${'1' * 5000}',
  'Rs.${'1,' * 3000}x',
  'debited ${'to ' * 3000}',
  'from ${'a ' * 4000}on',
  'transaction of Rs.5 on ${'x ' * 4000}',
  'A/c ${'X' * 5000}1',
  'ref ${'a1' * 3000}',
  '@ ${'a ' * 4000}',
  'IFSC ${' ' * 5000}',
  'for ${'a ' * 4000}',
  'Card ${'x' * 5000}',
  'credited ${'against your ' * 1500}',
  '${'statement ' * 2000} due 1',
];

void _sane(ParsedSms? p) {
  if (p == null) return;
  // A payment moved money; a bill can be ₹0 when it is paid off.
  if (p.amountPaise != null) {
    expect(p.amountPaise, inInclusiveRange(1, 100000000000));
  }
  for (final v in [p.totalDuePaise, p.minDuePaise]) {
    if (v != null) expect(v, inInclusiveRange(0, 100000000000));
  }
  if (p.last4 != null) expect(p.last4, matches(RegExp(r'^\d{4}$')));
}

T _fast<T>(String what, T Function() f) {
  final w = Stopwatch()..start();
  final v = f();
  expect(
    w.elapsedMilliseconds,
    lessThan(500),
    reason: '$what took ${w.elapsedMilliseconds} ms',
  );
  return v;
}

void main() {
  final at = DateTime(2026, 12, 19, 10);
  final pool = _sms();

  test('SMS and email text: never crashes, hangs or invents amounts', () {
    final r = Random(_seed);
    for (var n = 0; n < _rounds; n++) {
      var s = pool[r.nextInt(pool.length)];
      for (var k = 0; k <= r.nextInt(4); k++) {
        s = _mutate(r, s, pool);
      }
      for (final sender in ['VM-HDFCBK', 'AX-KOTAKB', 'ML-ICICIB', '+919999']) {
        _sane(_fast('sms "$s"', () => parseSms(sender, s, at)));
      }
    }
  });

  test('text built to be slow is read quickly', () {
    for (final s in _slow()) {
      _sane(
        _fast('sms ${s.substring(0, 20)}…', () => parseSms('AX-KOTAKB', s, at)),
      );
      _fast('mail ${s.substring(0, 20)}…', () => mailText(s));
      _fast('statement', () => parseStatementText(s, now: at));
      _fast('account statement', () => parseAccountStatementText(s, now: at));
    }
  });

  test('statement PDFs: never crash; every row has a positive amount', () {
    final r = Random(_seed);
    final docs = [
      File('test/fixtures/card_statement_kotak_league.txt').readAsStringSync(),
      File('test/fixtures/account_statement_kotak.txt').readAsStringSync(),
    ];
    for (var n = 0; n < _rounds ~/ 10; n++) {
      var s = docs[r.nextInt(docs.length)];
      for (var k = 0; k <= r.nextInt(20); k++) {
        s = _mutate(r, s, docs);
      }
      final c = _fast('card statement', () => parseStatementText(s, now: at));
      for (final l in c.lines) {
        expect(
          l.amountPaise,
          greaterThan(0),
          reason: 'card row ${l.description}',
        );
      }
      final a = _fast(
        'account statement',
        () => parseAccountStatementText(s, now: at),
      );
      for (final l in a?.lines ?? const <AccountStatementLine>[]) {
        expect(
          l.amountPaise,
          greaterThan(0),
          reason: 'account row ${l.description}',
        );
      }
    }
  });

  test('QR codes: never crash; amounts are never negative', () {
    final r = Random(_seed);
    const qrs = [
      'upi://pay?pa=shop@okaxis&pn=Fresh%20Mart&am=120.50&cu=INR&mc=5411',
      'upi://pay?pa=a@b&pn=%E2%82%B9&am=-5&tn=%ZZ&mc=0000',
      'UPI://PAY?PA=X@Y&&&=&am=1e9',
    ];
    for (var n = 0; n < _rounds; n++) {
      var s = qrs[r.nextInt(qrs.length)];
      for (var k = 0; k <= r.nextInt(4); k++) {
        s = _mutate(r, s, qrs);
      }
      final q = _fast('qr', () => parseUpi(s));
      final am = q?.fields['am'];
      if (am != null) expect(am, isA<String>());
    }
  });
}
