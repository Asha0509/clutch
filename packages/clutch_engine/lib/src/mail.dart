/// Bank emails (docs/gmail-plan.md): which ones to trust, and their text.
/// An email that passes Gmail's sender check for a bank's own domain is read
/// like an SMS from that bank's sender code, by the same templates.
library;

/// Bank mail domains → the bank's SMS sender code. A subdomain counts
/// (alerts.hdfcbank.net). Only domains the bank owns; `.bank.in` is open to
/// banks only. To confirm with testers' samples (catalogue GAPS.md).
const bankMailDomains = {
  'hdfcbank.net': 'HDFCBK',
  'hdfcbank.com': 'HDFCBK',
  'hdfc.bank.in': 'HDFCBK',
  'icicibank.com': 'ICICIB',
  'icici.bank.in': 'ICICIB',
  'sbicard.com': 'SBICRD',
  'axisbank.com': 'AXISBK',
  'axis.bank.in': 'AXISBK',
  'kotak.com': 'KOTAKB',
  'kotak.bank.in': 'KOTAKB',
  'hsbc.co.in': 'HSBCIN',
  'hsbc.bank.in': 'HSBCIN',
  'aubank.in': 'AUBANK',
  'au.bank.in': 'AUBANK',
  'indusind.com': 'INDUSB',
  'indusind.bank.in': 'INDUSB',
  'idfcfirstbank.com': 'IDFCFB',
  'idfcfirst.bank.in': 'IDFCFB',
  'yesbank.in': 'YESBNK',
  'yes.bank.in': 'YESBNK',
  'americanexpress.com': 'AMEXIN',
  'aexp.com': 'AMEXIN',
  'sbi.co.in': 'SBIINB',
  'sbi.bank.in': 'SBIINB',
  'federalbank.co.in': 'FEDBNK',
  'federal.bank.in': 'FEDBNK',
  'sc.com': 'SCBANK',
  'idbibank.in': 'IDBIBK',
  'idbi.bank.in': 'IDBIBK',
};

/// Gmail search for bank mail, [days] back or after [since].
String gmailQuery({int days = 180, DateTime? since}) {
  final from = bankMailDomains.keys.join(' OR ');
  final when = since == null
      ? 'newer_than:${days}d'
      : 'after:${since.millisecondsSinceEpoch ~/ 1000}';
  return 'from:($from) $when';
}

String? _codeFor(String domain) {
  final d = domain.toLowerCase();
  for (final e in bankMailDomains.entries) {
    if (d == e.key || d.endsWith('.${e.key}')) return e.value;
  }
  return null;
}

/// The SMS-style sender ("ML-HDFCBK") for a bank email, or null to ignore it.
/// [headers] in message order. Only the topmost Authentication-Results, the
/// one Gmail's own server (mx.google.com) added, counts: a sender can add
/// fake ones lower down. It must say DMARC passed for a bank domain, and the
/// From address must be on that domain.
String? mailSender(List<(String, String)> headers) {
  String? first(String name) => headers
      .where((h) => h.$1.toLowerCase() == name.toLowerCase())
      .map((h) => h.$2)
      .firstOrNull;
  final auth = first('Authentication-Results');
  if (auth == null || !auth.trimLeft().startsWith('mx.google.com')) {
    return null;
  }
  final m = RegExp(
    r'dmarc=(\w+)[^;]*?header\.from=([\w.-]+)',
    caseSensitive: false,
  ).firstMatch(auth);
  if (m == null || m[1]!.toLowerCase() != 'pass') return null;
  final dmarcDomain = m[2]!.toLowerCase();
  final from = first('From') ?? '';
  final address = RegExp(r'[\w.+-]+@([\w.-]+)').firstMatch(from)?[1];
  if (address == null || address.toLowerCase() != dmarcDomain) return null;
  final code = _codeFor(dmarcDomain);
  return code == null ? null : 'ML-$code';
}

/// For the debug report: the From domain of a mail that looks like it came
/// from a bank or card company, whether Gmail's DMARC check passed for that
/// domain, and whether Clutch reads it. Null for any other mail. Domains
/// only: never the address, subject or text.
({String domain, bool pass, bool read})? mailProbe(
  List<(String, String)> headers,
) {
  String? first(String name) => headers
      .where((h) => h.$1.toLowerCase() == name.toLowerCase())
      .map((h) => h.$2)
      .firstOrNull;
  final domain = RegExp(
    r'[\w.+-]+@([\w.-]+)',
  ).firstMatch(first('From') ?? '')?[1]?.toLowerCase();
  if (domain == null) return null;
  final labels = domain.split('.');
  final bankLike =
      _codeFor(domain) != null ||
      domain.endsWith('.bank.in') ||
      labels.any(
        (l) =>
            l.contains('bank') || l.contains('card') || _bankWords.contains(l),
      );
  if (!bankLike) return null;
  final auth = first('Authentication-Results') ?? '';
  final m = RegExp(
    r'dmarc=(\w+)[^;]*?header\.from=([\w.-]+)',
    caseSensitive: false,
  ).firstMatch(auth);
  final pass =
      auth.trimLeft().startsWith('mx.google.com') &&
      m != null &&
      m[1]!.toLowerCase() == 'pass' &&
      m[2]!.toLowerCase() == domain;
  return (domain: domain, pass: pass, read: mailSender(headers) != null);
}

const _bankWords = {
  'sbi',
  'hdfc',
  'icici',
  'axis',
  'kotak',
  'amex',
  'aexp',
  'federal',
  'scapia',
  'onecard',
  'getonecard',
  'idfc',
  'idfcfirst',
  'indusind',
  'hsbc',
  'yesbank',
  'aubank',
  'idbi',
  'rbl',
  'citi',
  'sc',
  'slice',
  'sliceit',
  'jupiter',
  'paytm',
  'phonepe',
  'cred',
  'bobfinancial',
};

/// Email HTML or text → one line of plain text, as an SMS would read.
String mailText(String body) => body
    .replaceAll(
      RegExp(
        r'<(style|script|head)[^>]*>.*?</\1>',
        caseSensitive: false,
        dotAll: true,
      ),
      ' ',
    )
    .replaceAll(
      RegExp(r'<br\s*/?>|</(p|div|tr|li|td)>', caseSensitive: false),
      ' ',
    )
    .replaceAll(RegExp(r'<[^>]+>'), ' ')
    .replaceAllMapped(
      RegExp(r'&(#\d+|#x[0-9a-f]+|\w+);', caseSensitive: false),
      (m) {
        final e = m[1]!.toLowerCase();
        if (e.startsWith('#x')) {
          return String.fromCharCode(int.parse(e.substring(2), radix: 16));
        }
        if (e.startsWith('#'))
          return String.fromCharCode(int.parse(e.substring(1)));
        return const {
              'nbsp': ' ',
              'amp': '&',
              'lt': '<',
              'gt': '>',
              'quot': '"',
              'apos': "'",
              'rsquo': "'",
              'ndash': '-',
              'rupee': '₹',
            }[e] ??
            ' ';
      },
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
