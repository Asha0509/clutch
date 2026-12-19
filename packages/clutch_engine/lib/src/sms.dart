// Bank SMS → structured facts. Pure Dart: the app reads the inbox and stores
// results; raw text never leaves this function.
//
// Order: the catalogue's bank templates (exact, per sender) → a generic
// parser for any bank (marked [ParsedSms.generic], lower trust).

import 'package:clutch_contract/clutch_contract.dart';

import 'score.dart' show bankKey;

enum SmsKind {
  cardSpend,
  cardRefund,
  reversal,
  upiDebit,
  upiCredit,
  accountDebit,
  accountCredit,
  statement,
  paymentReceived,
  dueReminder,
  mandate,
  mandateDebit,
  points,
}

class ParsedSms {
  const ParsedSms({
    required this.kind,
    required this.at,
    this.amountPaise,
    this.last4,
    this.merchant,
    this.refNo,
    this.totalDuePaise,
    this.minDuePaise,
    this.dueDate,
    this.points,
    this.bank,
    this.templateId,
    this.generic = false,
    this.cadence,
    this.debitOn,
    this.availableLimitPaise,
  });

  final SmsKind kind;
  final DateTime at;
  final int? amountPaise;
  final String? last4;

  /// As the bank wrote it ("AMAZON PAY INDIA PVT"); normalise before showing.
  final String? merchant;
  final String? refNo;
  final int? totalDuePaise;
  final int? minDuePaise;
  final DateTime? dueDate;
  final int? points;
  final String? bank;
  final String? templateId;

  /// Read by the any-bank fallback, not a bank template: ask the user to check.
  final bool generic;

  /// Mandates: "Frequency: Monthly", and the pre-debit notice's debit date.
  final Cadence? cadence;
  final DateTime? debitOn;

  /// A credit card's unused limit ("Avl Lmt: Rs 45,000"). Never a bank
  /// balance: only read when the message says "limit".
  final int? availableLimitPaise;
}

final _availLimitRe = _re(
  r'(?:avl|avbl|avail|available)\.?\s*(?:cr(?:edit)?\.?\s*)?(?:lmt|limit)\.?\s*(?:is|:|-|of)?\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);

int? _availLimit(String body, SmsKind kind) => switch (kind) {
  SmsKind.cardSpend ||
  SmsKind.cardRefund ||
  SmsKind.reversal ||
  SmsKind.paymentReceived => _paise(_availLimitRe.firstMatch(body)?.group(1)),
  _ => null,
};

/// 'VM-HDFCBK-S' → 'HDFCBK'. Phone numbers come back unchanged.
String smsSenderCode(String address) {
  final parts = address.toUpperCase().split('-');
  if (parts.length == 1) return parts.single;
  // 'VM-HDFCBK', 'VM-HDFCBK-S' (DLT suffix S/T/P/G).
  return parts[1];
}

// ponytail: sender codes as commonly seen; the team's real samples (and
// catalogue templates, which win) correct this.
const _senderBanks = {
  'HDFCBK': 'HDFC Bank',
  'ICICIB': 'ICICI Bank',
  'ICICIT': 'ICICI Bank',
  'SBICRD': 'SBI Card',
  'SBIINB': 'SBI',
  'AXISBK': 'Axis Bank',
  'KOTAKB': 'Kotak Mahindra Bank',
  'HSBCIN': 'HSBC',
  'HSBCIM': 'HSBC', // seen on the team's phones
  'ICICIO': 'ICICI Bank', // OTPs
  'FEDONE': 'Federal Bank', // OneCard
  'AUBANK': 'AU Small Finance Bank',
  'IDBIBK': 'IDBI Bank',
  'INDUSB': 'IndusInd Bank',
  'SCBANK': 'Standard Chartered',
  'FEDBNK': 'Federal Bank',
  'IDFCFB': 'IDFC FIRST Bank',
  'YESBNK': 'YES Bank',
  'AMEXIN': 'American Express',
};

/// The bank behind a sender code: catalogue templates first, then known
/// codes, else the code itself.
String bankForSender(String code, {List<SmsTemplate> templates = const []}) {
  for (final t in templates) {
    if (t.senders.contains(code)) return t.bank;
  }
  return _senderBanks[code] ?? _bankNames[_bankish.stringMatch(code)] ?? code;
}

/// May a message from [code] change the dates, dues or points of a card of
/// [bank]? A code we know is a bank's own; any other must name this bank.
bool senderSpeaksFor(
  String code,
  String bank, {
  List<SmsTemplate> templates = const [],
}) =>
    _senderBanks.containsKey(code) ||
    templates.any((t) => t.senders.contains(code)) ||
    bankKey(bankForSender(code)) == bankKey(bank);

// Bank names only: generic tokens (BK, BANK, CARD) can be registered by any
// business sender, which could then plant fake transactions.
// At the start, so REUNION or BOBBYS-like names inside a word don't count; SBI
// also ends real codes (CBSSBI, ATMSBI).
final _bankish = RegExp(
  r'^(?:ICICI|HDFC|AXIS|KOTAK|HSBC|SBI|IDFC|INDUS|AMEX|CITI(?=B)|RBL|YESB|AUBANK|FEDB|BOB(?!B)|PNB|CANARA|CANBNK|UNIONB|IDBI|SCBANK)|SBI$',
);

const _bankNames = {
  'ICICI': 'ICICI Bank',
  'HDFC': 'HDFC Bank',
  'AXIS': 'Axis Bank',
  'KOTAK': 'Kotak Mahindra Bank',
  'HSBC': 'HSBC',
  'SBI': 'SBI',
  'IDFC': 'IDFC FIRST Bank',
  'INDUS': 'IndusInd Bank',
  'AMEX': 'American Express',
  'YESB': 'YES Bank',
  'AUBANK': 'AU Small Finance Bank',
  'FEDB': 'Federal Bank',
  'IDBI': 'IDBI Bank',
  'SCBANK': 'Standard Chartered',
};

/// Bank sender IDs only: letters, not phone numbers, and bank-like.
bool isFinancialSender(
  String address, {
  List<SmsTemplate> templates = const [],
}) {
  final code = smsSenderCode(address);
  if (!RegExp(r'^[A-Z0-9]{3,9}$').hasMatch(code) ||
      RegExp(r'^\d+$').hasMatch(code)) {
    return false;
  }
  return templates.any((t) => t.senders.contains(code)) ||
      _senderBanks.containsKey(code) ||
      _bankish.hasMatch(code);
}

// An OTP message gives a code. "Processed without One Time Password (OTP)"
// (an autopay that ran) doesn't count.
final _otp = RegExp(
  r'(?<!without )(?<!without one[- ]time password \()\b(?:OTP\b|one[- ]time password|verification code)',
  caseSensitive: false,
);
final _promo = RegExp(
  r'pre-?approved|apply now|click here to apply|get up to|limited period offer|eligible for a loan',
  caseSensitive: false,
);
final _byAmount = RegExp(
  r'(?:debited|credited)\s+by\s+([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  caseSensitive: false,
);
final _amount = RegExp(
  r'(?:rs\.?|inr|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  caseSensitive: false,
);
final _moneyVerb = RegExp(
  r'debited|credited|spent|used|charged|withdrawn|paid|refund|revers|transaction|txn|purchase|statement|due',
  caseSensitive: false,
);

final _declined = RegExp(
  r'declined|could not be processed',
  caseSensitive: false,
);

/// Looks like a money message worth keeping as "unparsed" if nothing reads it.
bool looksTransactional(String body) =>
    !_declined.hasMatch(body) &&
    !_otp.hasMatch(body) &&
    !_promo.hasMatch(body) &&
    _amount.hasMatch(body) &&
    _moneyVerb.hasMatch(body);

/// Reads one bank SMS. Null = not a money fact we understand (or an OTP/ad).
ParsedSms? parseSms(
  String sender,
  String body,
  DateTime receivedAt, {
  List<SmsTemplate> templates = const [],
}) {
  final p = _parseSms(sender, body, receivedAt, templates);
  // "Rs.0.00 debited" (a card check, a ₹0 mandate) moved no money.
  return p?.amountPaise == 0 ? null : p;
}

ParsedSms? _parseSms(
  String sender,
  String body,
  DateTime receivedAt,
  List<SmsTemplate> templates,
) {
  if (_otp.hasMatch(body) || _promo.hasMatch(body)) return null;
  final code = smsSenderCode(sender);
  for (final t in templates) {
    if (!t.senders.contains(code)) continue;
    final m = RegExp(
      t.pattern,
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(body);
    if (m == null) continue;
    String? g(String name) =>
        m.groupNames.contains(name) ? m.namedGroup(name)?.trim() : null;
    final kind = _kindByName[t.kind] ?? SmsKind.cardSpend;
    return ParsedSms(
      kind: kind,
      availableLimitPaise: _availLimit(body, kind),
      at: _date(g('date'), receivedAt) ?? receivedAt,
      amountPaise: _paise(g('amount')),
      last4: _last4(g('last4')),
      merchant: g('merchant'),
      refNo: g('ref'),
      totalDuePaise: _paise(g('total')),
      minDuePaise: _paise(g('min')),
      dueDate: _date(g('due'), receivedAt),
      points: _int(g('points')),
      bank: t.bank,
      templateId: t.id,
    );
  }
  return _generic(body, receivedAt);
}

const _kindByName = {
  'card_spend': SmsKind.cardSpend,
  'card_refund': SmsKind.cardRefund,
  'reversal': SmsKind.reversal,
  'upi_debit': SmsKind.upiDebit,
  'upi_credit': SmsKind.upiCredit,
  'account_debit': SmsKind.accountDebit,
  'account_credit': SmsKind.accountCredit,
  'statement': SmsKind.statement,
  'payment_received': SmsKind.paymentReceived,
  'due_reminder': SmsKind.dueReminder,
  'mandate': SmsKind.mandate,
  'mandate_debit': SmsKind.mandateDebit,
  'points': SmsKind.points,
};

RegExp _re(String p) => RegExp(p, caseSensitive: false);

final _last4Re = _re(
  r'(?:card|a/c|acct|account|ac)\s*(?:no\.?\s*|number\s*)?:?\s*(?:ending\s*(?:with|in)?\s*)?[x*]*\s*(\d{4})\b',
);
final _refRe = _re(
  r'(?:upi\s*ref(?:erence)?(?:\s*(?:no|number))?|ref(?:erence)?\s*(?:no|number)?|rrn|txn\s*id)\.?\s*(?:\(rrn\))?\s*[:#-]?\s*((?=[a-z]*\d)[a-z0-9]{6,})',
);
final _fromShopRe = _re(
  r"\b(?:from|by)\s+([a-z0-9@][a-z0-9 &.*'_@/-]{1,60}?)(?=\s+(?:on|at|via|ref|dated|for|avl|avbl|upi|txn|is|will|has|in|under)\b|\s*[.,;(]|\s*$)",
);
final _merchantRe = _re(
  r"\b(?:at|to|towards|info:?)\s+([a-z0-9@][a-z0-9 &.*'_@/-]{1,60}?)(?=\s+(?:on|at|via|ref|refno|dated|for|from|avl|avbl|upi|txn|using|is|under|through)\b|\s*[.,;(]|\s*$)",
);

/// "against merchant OSCASHFREE" (payment gateway), "Sender Name: SUNIL MEHTA".
final _namedPartyRe = _re(
  r"(?:against merchant|sender name\s*:)\s*([a-z0-9@][a-z0-9 &.*'_@/-]{1,60}?)(?=\s+(?:sender|amount|transaction|if|on)\b|\s*[.,;(]|\s*$)",
);

/// "Your transaction of Rs.649.00 on YOUTUBE using … Debit Card" (Kotak email).
final _onUsingRe = _re(
  r"transaction of (?:rs\.?|inr|₹)\s*[0-9][0-9,.]*\s+on\s+([a-z0-9@][a-z0-9 &.*'_@/-]{1,60}?)\s+using\b",
);

/// "Card X1234 @UPI_PAYEE NAME 02-11-2026" (YES Bank): a payee after a lone @.
final _atPayeeRe = _re(
  r"(?:^|\s)@\s*(?:upi_)?([a-z0-9][a-z0-9 &.*'_-]{1,60}?)(?=\s+\d{1,2}[-/]|\s*[.,;]|\s*$)",
);
final _vpaRe = _re(r'\b(?:vpa\s*)?([a-z0-9._-]+@[a-z]{2,})\b');
final _totalRe = _re(
  r'(?:total\s*(?:amount\s*|amt\s*)?due|bill(?:\s*amount)?)\s*(?:is|of|:)?\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);
final _minRe = _re(
  r'min(?:imum)?\.?\s*(?:amount\s*|amt\s*)?due\s*(?:is|of|:)?\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);
final _dueDateRe = _re(
  r'(?:due\s*(?:date|on|by)|pay\s*by|payable\s*by)\s*(?:is|:)?\s*([0-9]{1,2}[-/ ][a-z0-9]{2,9}[-/ ,]*[0-9]{2,4})',
);
final _txnDateRe = _re(
  r'\b(?:on|dated)\s+([0-9]{1,2}[-/ ][a-z0-9]{2,9}[-/ ,]*[0-9]{2,4})',
);

ParsedSms? _generic(String body, DateTime receivedAt) {
  final b = body.toLowerCase();
  // SBI UPI: "A/C X1234 debited by 250.0 ... trf to SHOP", no Rs before it.
  final amount = _paise(
    (_amount.firstMatch(body) ?? _byAmount.firstMatch(body))?.group(1),
  );
  final last4 = _last4Re.firstMatch(body)?.group(1);
  var ref = _refRe.firstMatch(body)?.group(1);
  final at =
      _date(_txnDateRe.firstMatch(body)?.group(1), receivedAt) ?? receivedAt;
  final isCard = RegExp(r'credit card|debit card|\bcard\b').hasMatch(b);
  final isUpi = b.contains('upi') || b.contains('vpa');

  // Statements and dues first: they also mention amounts and "card".
  final total = _paise(_totalRe.firstMatch(body)?.group(1));
  final billReady = RegExp(r'bill .*(?:is ready|generated)').hasMatch(b);
  if (total != null &&
      (b.contains('statement') || b.contains('due') || billReady)) {
    return ParsedSms(
      kind: b.contains('statement') || billReady
          ? SmsKind.statement
          : SmsKind.dueReminder,
      at: receivedAt,
      last4: last4,
      totalDuePaise: total,
      minDuePaise: _paise(_minRe.firstMatch(body)?.group(1)),
      dueDate: _date(_dueDateRe.firstMatch(body)?.group(1), receivedAt),
      generic: true,
    );
  }
  if (amount == null) return null;
  // A declined payment moved no money.
  if (_declined.hasMatch(b)) return null;

  SmsKind? kind;
  if (RegExp(r'mandate|autopay|e-nach|standing instruction').hasMatch(b)) {
    // "will be debited on 25-Nov" is the pre-debit notice, not the debit.
    kind =
        (b.contains('debited') || b.contains('has been processed')) &&
            !b.contains('will be')
        ? SmsKind.mandateDebit
        : SmsKind.mandate;
  } else if (b.contains('refund')) {
    // Only the money arriving: "refund initiated / will be credited in 5-7
    // days" is followed by a second message when it is, and would count twice.
    if (RegExp(r'initiated|will be|within \d|request').hasMatch(b) ||
        !RegExp(r'credited|processed|received|refunded').hasMatch(b)) {
      return null;
    }
    kind = SmsKind.cardRefund;
  } else if (b.contains('revers') ||
      RegExp(
        r'credited .*against your (?:recent )?\w* ?(?:card )?transaction',
      ).hasMatch(b)) {
    kind = SmsKind.reversal;
  } else if (RegExp(
    r'payment .*received|received .*payment|thank you for (your )?payment',
  ).hasMatch(b)) {
    kind = SmsKind.paymentReceived;
  } else if (RegExp(r'\b(spent|used|charged|purchase)\b').hasMatch(b) ||
      (isCard && b.contains('debited') && !b.contains('a/c')) ||
      (isCard && RegExp(r'transaction of .* has been processed').hasMatch(b))) {
    kind = isUpi && !isCard ? SmsKind.upiDebit : SmsKind.cardSpend;
  } else if (RegExp(r'debited|withdrawn|\bsent\b|\bpaid\b').hasMatch(b)) {
    kind = isUpi ? SmsKind.upiDebit : SmsKind.accountDebit;
  } else if (b.contains('credited') || b.contains('received')) {
    kind = isUpi ? SmsKind.upiCredit : SmsKind.accountCredit;
  }
  if (kind == null) return null;

  String? merchant =
      (_namedPartyRe.firstMatch(body) ??
              _onUsingRe.firstMatch(body) ??
              _atPayeeRe.firstMatch(body) ??
              _merchantRe.firstMatch(body))
          ?.group(1)
          ?.trim();
  // "to your Kotak Bank Account", "to raise a dispute": not a shop.
  if (merchant != null && _notAParty.hasMatch(merchant)) merchant = null;
  // Money in names the payer after "from".
  if (kind == SmsKind.upiCredit || kind == SmsKind.accountCredit) {
    final from = _fromShopRe.firstMatch(body)?.group(1)?.trim();
    if (from != null && !_notAParty.hasMatch(from)) merchant = from;
  }
  if (isUpi) merchant = _vpaRe.firstMatch(body)?.group(1) ?? merchant;
  // A refund names the shop after "from" ("credited to your card … from
  // AMAZON"); "to" there is the user's own card.
  if (kind == SmsKind.cardRefund || kind == SmsKind.reversal) {
    final from = _fromShopRe.firstMatch(body)?.group(1)?.trim();
    if (from != null &&
        !RegExp(
          r'\b(bank|card|a/c|account)\b',
          caseSensitive: false,
        ).hasMatch(from)) {
      merchant = from;
    }
  }
  // Card spend over UPI (RuPay credit): "at UPI-[K-]<ref>-<payee>" (Kotak).
  final upiPayee = RegExp(
    r'^UPI-(?:[A-Z]-)?(\d{6,})-(.+)$',
  ).firstMatch(merchant ?? '');
  if (upiPayee != null) {
    ref ??= upiPayee.group(1);
    merchant = upiPayee.group(2);
  }
  final isMandate = kind == SmsKind.mandate || kind == SmsKind.mandateDebit;
  if (isMandate) {
    merchant = _mandatePayeeRe.firstMatch(body)?.group(1)?.trim() ?? merchant;
  }
  return ParsedSms(
    kind: kind,
    availableLimitPaise: _availLimit(body, kind),
    at: at,
    amountPaise: amount,
    last4: last4,
    merchant: merchant,
    refNo: ref,
    generic: true,
    cadence: isMandate ? _cadence(b) : null,
    debitOn: kind == SmsKind.mandate
        ? _date(_debitOnRe.firstMatch(body)?.group(1), receivedAt)
        : null,
  );
}

final _notAParty = _re(
  r'^(?:your|you|my)\b|\b(?:a/c|account|raise a dispute|report a fraud|check|view)\b',
);

/// "for NETFLIX on", "towards LIC OF INDIA set up", "to youtube@okaxis."
final _mandatePayeeRe = _re(
  r"\b(?:for|towards|to|in favour of)\s+(?!rs\b|inr\b|₹|your\b|e-mandate\b)([a-z0-9@][a-z0-9 &.*'_@/-]{1,60}?)(?=\s+(?:on|will|set|from|via|ref|is|has|using|frequency)\b|\s*[,;(]|\.(?:\s|$)|\s*$)",
);
final _debitOnRe = _re(
  r'(?:debited|deducted)\b.*?\bon\s+(\d{1,2}[-/ ][a-z0-9]{2,9}[-/ ]\d{2,4})',
);

Cadence? _cadence(String b) => switch (RegExp(
  r'\b(weekly|monthly|quarterly|yearly|annually|annual)\b',
).firstMatch(b)?.group(1)) {
  'weekly' => Cadence.weekly,
  'monthly' => Cadence.monthly,
  'quarterly' => Cadence.quarterly,
  'yearly' || 'annually' || 'annual' => Cadence.yearly,
  _ => null,
};

int? _paise(String? s) {
  if (s == null) return null;
  final v = double.tryParse(s.replaceAll(',', ''));
  // Over ₹100 crore is a misread or a made-up message.
  return v == null || v > 1e9 ? null : (v * 100).round();
}

int? _int(String? s) => s == null ? null : int.tryParse(s.replaceAll(',', ''));

String? _last4(String? s) {
  if (s == null) return null;
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.length >= 4 ? d.substring(d.length - 4) : null;
}

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

/// dd-mm-yy, dd/mm/yyyy, dd-MMM-yy, dd MMM yyyy, yyyy-mm-dd. Two-digit years
/// are 20xx. Null if unreadable or implausible (more than a year from [ref]).
DateTime? _date(String? s, DateTime ref) {
  if (s == null) return null;
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(s);
  int? d, m, y;
  if (iso != null) {
    y = int.parse(iso[1]!);
    m = int.parse(iso[2]!);
    d = int.parse(iso[3]!);
  } else {
    final p = RegExp(
      r'^(\d{1,2})[-/ ]([a-z]{3,9}|\d{1,2})[-/ ,]*(\d{2,4})',
      caseSensitive: false,
    ).firstMatch(s.trim());
    if (p == null) return null;
    d = int.parse(p[1]!);
    final mm = p[2]!.toLowerCase();
    m = int.tryParse(mm) ?? _months[mm.substring(0, 3)];
    y = int.parse(p[3]!);
    if (y < 100) y += 2000;
  }
  if (m == null || m < 1 || m > 12 || d < 1 || d > 31) return null;
  // Paid at 23:59, SMS arrives at 00:01 with yesterday's date: anchor to 23:59
  // instead of 00:01 yesterday (which would be 24h off for pending-payment match).
  final refDay = DateTime(ref.year, ref.month, ref.day);
  final parsedDay = DateTime(y, m, d);
  final justPastMidnight =
      ref.hour == 0 &&
      ref.minute < 30 &&
      refDay.difference(parsedDay).inDays == 1;
  final t = justPastMidnight
      ? DateTime(y, m, d, 23, 59)
      : DateTime(y, m, d, ref.hour, ref.minute);
  return t.difference(ref).inDays.abs() > 400 ? null : t;
}

/// For the shareable "unparsed" report: digits → X, VPA names hidden, and
/// the words after to/from/at/by (payees, shops) replaced, so the kept text
/// names nobody. The bank's own wording stays, so a format can still be added.
String redactSms(String body) => body
    .replaceAllMapped(_vpaRe, (m) => '***@${m[1]!.split('@').last}')
    .replaceAllMapped(_payeeRe, (m) => '${m[1]}[name] ')
    .replaceAll(RegExp(r'\d'), 'X')
    .replaceAll(RegExp(r' +'), ' ')
    .trim();

final _payeeRe = RegExp(
  r"(\b(?:to|from|at|by|towards|info:?)\s+)"
  r"((?:(?!(?:on|ref|your|a/c|ac|acct|account|card|avl|upi|via|for|the|is|was|has|rs\.?|inr)\b)"
  r"[A-Za-z][A-Za-z&'.-]*\s*){1,4})",
  caseSensitive: false,
);

final _noise = RegExp(
  r'\b(pvt|private|ltd|limited|llp|inc|india|in|technologies|retail|services|payments?|online|com|www)\b|[*_.]+',
  caseSensitive: false,
);
final _gateway = RegExp(
  r'^(payu|razorpay|rzp|cashfree|ccavenue|billdesk|paytm|phonepe|bharatpe|pinelabs|easebuzz)\s*[*/-]?\s*',
  caseSensitive: false,
);

/// "PAYU*SWIGGY" / "AMAZON PAY INDIA PVT" → the catalogue store if one
/// matches, else a tidy title-cased name.
({String name, MerchantEntry? known}) normaliseSmsMerchant(
  String raw,
  Catalogue c,
) {
  var s = raw.trim();
  if (s.contains('@')) s = s.split('@').first; // VPA: local part
  s = s.replaceFirst(_gateway, '');
  final cleaned = s
      .replaceAll(_noise, ' ')
      .replaceAll(RegExp(r'[^A-Za-z0-9& ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final key = ' ${cleaned.toLowerCase()} ';
  MerchantEntry? known;
  var best = 0;
  for (final m in c.merchants) {
    for (final n in m.names) {
      final nk = n.toLowerCase().replaceAll(RegExp(r'[^a-z0-9& ]'), ' ').trim();
      if (nk.length > best && key.contains(' $nk ')) {
        known = m;
        best = nk.length;
      }
    }
  }
  if (known != null) return (name: known.names.first, known: known);
  final title = cleaned
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
  return (name: title.isEmpty ? raw.trim() : title, known: null);
}

// --- Statement PDFs (SPEC §3.2): the same reader over the PDF's text ---

/// One line of a card statement's transaction table.
class StatementLine {
  const StatementLine({
    required this.at,
    required this.description,
    required this.amountPaise,
    this.isCredit = false,
    this.isPayment = false,
  });
  final DateTime at;
  final String description;
  final int amountPaise;

  /// "Cr": payment or refund, not spending.
  final bool isCredit;

  /// Listed under the statement's "Payments and Other Credits" section.
  /// A credit there without refund words is the bill being paid.
  final bool isPayment;
}

class ParsedStatement {
  const ParsedStatement({
    this.last4,
    this.statementDate,
    this.dueDate,
    this.totalDuePaise,
    this.minDuePaise,
    this.pointsBalance,
    this.creditLimitPaise,
    this.lines = const [],
  });
  final String? last4;

  /// The card's total credit limit, not the available or cash limit.
  final int? creditLimitPaise;
  final DateTime? statementDate;
  final DateTime? dueDate;
  final int? totalDuePaise;
  final int? minDuePaise;
  final int? pointsBalance;
  final List<StatementLine> lines;
}

final _stmtDateRe = _re(
  r'(?:statement|billing)\s*date\s*:?\s*([0-9]{1,2}[-/ ][a-z0-9]{2,9}[-/ ,]*[0-9]{2,4})',
);
final _stmtDueRe = _re(
  r'(?:payment\s*)?due\s*date\s*:?\s*([0-9]{1,2}[-/ ][a-z0-9]{2,9}[-/ ,]*[0-9]{2,4})',
);
final _creditLimitRe = _re(
  r'credit\s*limit\s*(?:\(.{0,12}?\))?\s*:?\s*(?:rs\.?|inr|₹|`)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);

/// "Credit Limit 2,00,000", skipping "Available Credit Limit" and "Cash Limit".
int? _creditLimit(String text) {
  for (final m in _creditLimitRe.allMatches(text)) {
    final before = text
        .substring(m.start < 16 ? 0 : m.start - 16, m.start)
        .toLowerCase();
    if (RegExp(r'avail|avl|cash|unused').hasMatch(before)) continue;
    return _paise(m.group(1));
  }
  return null;
}

final _stmtTotalRe = _re(
  r'total\s*(?:amount\s*)?(?:due|dues|payable)\s*(?:\([a-z]{2,5}\))?\s*:?\s*(?:rs\.?|inr|₹|`)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);
final _stmtMinRe = _re(
  r'min(?:imum)?\.?\s*(?:amount\s*)?(?:due|payable)\s*(?:\([a-z]{2,5}\))?\s*:?\s*(?:rs\.?|inr|₹|`)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
);
final _stmtPointsRe = _re(
  r'(?:reward\s*)?points?\b[^\n]{0,60}?closing\s*balance\s*:?\s*([0-9][0-9,]*)|closing\s*(?:reward\s*)?points?\s*(?:balance)?\s*:?\s*([0-9][0-9,]*)',
);
final _stmtLast4Re = _re(
  r'card\s*(?:no\.?|number)?\s*:?\s*[0-9x*\s]{6,}?([0-9]{4})\b',
);
// "League Credit Card X8007" (Kotak), "Card XX1111".
final _stmtLast4ShortRe = _re(r'\bcard\s+[x*]{1,4}\s?([0-9]{4})\b');

/// A rewards table: a header row ending in "Points available" / "Closing
/// balance" and a row of numbers under it; the last number is the balance.
int? _tablePoints(List<String> lines) {
  final head = _re(r'(?:points?\s*available|closing\s*balance)\s*$');
  final nums = RegExp(r'^[\s0-9,.+=()⊕⊖-]+$');
  for (var i = 0; i + 1 < lines.length; i++) {
    if (!head.hasMatch(lines[i]) || !nums.hasMatch(lines[i + 1])) continue;
    final last = RegExp(r'[0-9][0-9,]*').allMatches(lines[i + 1]).lastOrNull;
    return int.tryParse(last?[0]?.replaceAll(',', '') ?? '');
  }
  return null;
}

/// "UPI-K-629915171908-K39 KFC AMEERPET (Convert To EMI)" → "K39 KFC AMEERPET".
String _cleanStmtDesc(String d) => d
    .replaceFirst(RegExp(r'^UPI-(?:[A-Z]-)?\d{6,}-', caseSensitive: false), '')
    .replaceAll(
      RegExp(r'\(\s*convert\s+to\s+emi\s*\)', caseSensitive: false),
      '',
    )
    .replaceAll(RegExp(r'\s{2,}'), ' ')
    .trim();

// A dateless line naming a section: "Payments and Other Credits" starts the
// bill payments; "Purchases made in this cycle" etc. ends them.
final _paymentsHeadRe = _re(
  r'^\s*payments?\s*(?:and|&)\s*(?:other\s*)?credits?\s*$',
);
final _otherHeadRe = _re(
  r'^\s*(?:purchases?|spends?|retail|domestic|international|emi|fees?|other\s+charges)\b',
);
// "12/11/2026  AMAZON PAY INDIA  1,249.00 Cr", "12 Nov 26 SWIGGY 349.00"
final _stmtLineRe = _re(
  // A credit is marked "Cr"/"C", or by a sign: "-150.00", "150.00-", "(150.00)".
  r'^\s*([0-9]{1,2}[-/ ](?:[0-9]{1,2}|[a-z]{3})[-/ ][0-9]{2,4})\s+(?:[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?\s+)?(.+?)\s+([-(]?)\s*(?:rs\.?|inr|₹)?\s*([0-9][0-9,]*\.[0-9]{2})\s*([-)]?)\s*(?:(cr|dr|c|d)\.?)?\s*$',
);

/// Reads a card statement's text (from the PDF). Any field it can't find is
/// null; transaction lines are those that look like "date  description  amount [Cr]".
ParsedStatement parseStatementText(String text, {required DateTime now}) {
  // A real statement is far smaller; a made-up one must not stall the phone.
  if (text.length > 2000000) text = text.substring(0, 2000000);
  final statementDate = _date(_stmtDateRe.firstMatch(text)?.group(1), now);
  final ref = statementDate ?? now;
  final points = _stmtPointsRe.firstMatch(text);
  final rows = text.split('\n');
  var inPayments = false;
  final lines = <StatementLine>[];
  for (final l in rows) {
    if (l.length > 500) continue;
    final m = _stmtLineRe.firstMatch(l);
    if (m == null) {
      if (_paymentsHeadRe.hasMatch(l)) inPayments = true;
      if (_otherHeadRe.hasMatch(l)) inPayments = false;
      continue;
    }
    final at = _date(m[1], ref);
    final paise = _paise(m[4]);
    if (at == null || paise == null || paise == 0) continue;
    lines.add(
      StatementLine(
        at: DateTime(at.year, at.month, at.day),
        description: _cleanStmtDesc(m[2]!),
        amountPaise: paise,
        isCredit:
            (m[6] ?? '').toLowerCase().startsWith('c') ||
            m[3]!.isNotEmpty ||
            m[5]!.isNotEmpty,
        isPayment: inPayments,
      ),
    );
  }
  return ParsedStatement(
    last4:
        _stmtLast4Re.firstMatch(text)?.group(1) ??
        _stmtLast4ShortRe.firstMatch(text)?.group(1),
    statementDate: statementDate,
    dueDate: _date(_stmtDueRe.firstMatch(text)?.group(1), ref),
    totalDuePaise: _paise(_stmtTotalRe.firstMatch(text)?.group(1)),
    minDuePaise: _paise(_stmtMinRe.firstMatch(text)?.group(1)),
    creditLimitPaise: _creditLimit(text),
    pointsBalance:
        int.tryParse(
          (points?.group(1) ?? points?.group(2) ?? '').replaceAll(',', ''),
        ) ??
        _tablePoints(rows),
    lines: lines,
  );
}

// --- bank account statements (savings / current) ---

/// One row of an account statement. [isCredit] comes from the running
/// balance: the PDF's text loses which column (withdrawal or deposit) the
/// amount was in.
class AccountStatementLine {
  const AccountStatementLine({
    required this.at,
    required this.description,
    required this.amountPaise,
    required this.isCredit,
    this.directionKnown = true,
  });
  final DateTime at;
  final String description;
  final int amountPaise;
  final bool isCredit;

  /// False when the running balance didn't show money in or out: then
  /// [isCredit] is false only as a placeholder, and the user is asked.
  final bool directionKnown;

  /// The payee in "UPI/RK CAFE/UTIB/…", "PCD/1234/GOOGLE CLOUD/…", else the
  /// description up to its first "/".
  String get payee {
    final d = description.trim();
    // "CHRG:SMS ALERT FEE FOR THE MONTH OF OCT26": one name for all charges.
    if (RegExp(r'^chrg\b', caseSensitive: false).hasMatch(d)) {
      return 'Bank charges';
    }
    final upi = RegExp(
      r'^upi/([^/]+?)\s*(?:/|$)',
      caseSensitive: false,
    ).firstMatch(d);
    if (upi != null) return upi[1]!.trim();
    final card = RegExp(
      r'^(?:pcd|pos)/\d*/([^/]+)',
      caseSensitive: false,
    ).firstMatch(d);
    if (card != null) return card[1]!.trim();
    final ft = RegExp(
      r'sent\s+ft\s+([a-z .]+?)(?:\s+\d|$)',
      caseSensitive: false,
    ).firstMatch(d);
    if (ft != null) return ft[1]!.trim();
    return d.split('/').first.trim();
  }

  /// Paid by debit card (POS / online), by UPI, or other (transfers).
  bool get byDebitCard => RegExp(
    r'^(?:pcd|pos|atm|ecom)\b',
    caseSensitive: false,
  ).hasMatch(description.trim());
  bool get byUpi =>
      RegExp(r'^upi', caseSensitive: false).hasMatch(description.trim());
}

class ParsedAccountStatement {
  const ParsedAccountStatement({
    this.accountLast4,
    this.lines = const [],
    this.bank,
  });
  final String? accountLast4;
  final List<AccountStatementLine> lines;

  /// The bank, from the statement's IFSC code ("KKBK0007463" → Kotak), or null.
  final String? bank;
}

/// IFSC prefix → bank, named as [bankForSender] names it.
const _ifscBanks = {
  'KKBK': 'Kotak Mahindra Bank',
  'HDFC': 'HDFC Bank',
  'ICIC': 'ICICI Bank',
  'SBIN': 'SBI',
  'UTIB': 'Axis Bank',
  'IDFB': 'IDFC FIRST Bank',
  'YESB': 'YES Bank',
  'FDRL': 'Federal Bank',
  'INDB': 'IndusInd Bank',
  'IBKL': 'IDBI Bank',
  'AUBL': 'AU Small Finance Bank',
  'SCBL': 'Standard Chartered',
  'HSBC': 'HSBC',
  'BARB': 'Bank of Baroda',
  'PUNB': 'Punjab National Bank',
  'CNRB': 'Canara Bank',
  'UBIN': 'Union Bank of India',
  'RATN': 'RBL Bank',
};
// Only the code labelled IFSC: rows (NEFT and the like) carry other banks' codes.
final _ifscRe = RegExp(
  r'IFSC(?:\s*code)?\s*[:.-]?\s*([A-Z]{4})0[A-Z0-9]{6}\b',
  caseSensitive: false,
);

final _acctNoRe = _re(
  r'(?:account|a/c)\s*(?:no\.?|number)\s*:?\s*[x*0-9 ]*?([0-9]{4})\b',
);
final _openingRe = _re(
  r'opening\s+balance[^\d\n]{0,400}?(-?[0-9][0-9,]*\.[0-9]{2})',
);
// "3  02 Nov 2026  UPI/RK CAFE/UTIB/…  UPI-123456789012  45.00  1,234.50"
final _acctRowRe = _re(
  r'^\s*(?:\d{1,4}\s+)?([0-9]{1,2}[-/ ](?:[a-z]{3}|[0-9]{1,2})[-/ ][0-9]{2,4})\s+(.+?)\s+([0-9][0-9,]*\.[0-9]{2})\s+(-?[0-9][0-9,]*\.[0-9]{2})\s*(?:cr|dr)?\s*$',
);
// Page headers and footers between rows: never part of a description.
final _acctNoiseRe = _re(
  r'statement|page\s*\d|account\s*(?:no|type|status)|transactions|#\s*date|opening\s+balance|closing\s+balance|value\s*date|withdrawal|deposit|balance\s*$',
);

/// Reads a bank account statement: null if the text isn't one (no opening
/// balance, or no withdrawal and deposit columns). A row whose direction the
/// balance doesn't settle comes back with `directionKnown: false`, not guessed.
ParsedAccountStatement? parseAccountStatementText(
  String text, {
  required DateTime now,
}) {
  if (text.length > 2000000) text = text.substring(0, 2000000);
  final opening = _openingRe.firstMatch(text);
  final lower = text.toLowerCase();
  if (opening == null ||
      !lower.contains('withdrawal') && !lower.contains('debit') ||
      !lower.contains('deposit') && !lower.contains('credit')) {
    return null;
  }
  int? balance = _signedPaise(opening[1]);
  final rows = <({DateTime at, String desc, int amount, bool? credit})>[];
  var open = false; // the last line was a row or its continuation
  for (final l in text.split('\n')) {
    if (l.length > 500) continue;
    final m = _acctRowRe.firstMatch(l);
    if (m != null) {
      final at = _date(m[1], now);
      final amount = _paise(m[3]);
      final next = _signedPaise(m[4]);
      if (at == null || amount == null || next == null) {
        open = false;
        continue;
      }
      if (amount == 0) {
        // A "0.00" row moved no money: keep the balance, save no payment.
        balance = next;
        open = false;
        continue;
      }
      final bool? credit = balance == null
          ? null
          : balance - amount == next
          ? false
          : balance + amount == next
          ? true
          : null;
      balance = next;
      // The reference column ("UPI-1234…", "k12Tzz9R…") ends the description.
      final desc = m[2]!.replaceFirst(
        RegExp(r'\s+(?:upi-\d+|[a-z0-9]{12,})$', caseSensitive: false),
        '',
      );
      rows.add((
        at: DateTime(at.year, at.month, at.day),
        desc: desc.trim(),
        amount: amount,
        credit: credit,
      ));
      open = true;
    } else if (open && l.trim().isNotEmpty && !_acctNoiseRe.hasMatch(l)) {
      final r = rows.removeLast();
      rows.add((
        at: r.at,
        desc: '${r.desc} ${l.trim()}',
        amount: r.amount,
        credit: r.credit,
      ));
    } else if (l.trim().isNotEmpty) {
      open = false;
    }
  }
  return ParsedAccountStatement(
    accountLast4: _acctNoRe.firstMatch(text)?.group(1),
    bank: _ifscBanks[_ifscRe.firstMatch(text)?.group(1)?.toUpperCase()],
    lines: [
      for (final r in rows)
        AccountStatementLine(
          at: r.at,
          description: r.desc,
          amountPaise: r.amount,
          isCredit: r.credit ?? false,
          directionKnown: r.credit != null,
        ),
    ],
  );
}

int? _signedPaise(String? s) {
  if (s == null) return null;
  final neg = s.trim().startsWith('-');
  final p = _paise(s.replaceFirst('-', ''));
  return p == null ? null : (neg ? -p : p);
}
