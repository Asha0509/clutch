import 'package:clutch_contract/clutch_contract.dart';

import 'types.dart';

/// Fields of a `upi://pay?...` string. Keys are lower-cased.
class UpiQr {
  const UpiQr(this.fields);
  final Map<String, String> fields;

  String? get payeeVpa => fields['pa'];
  String? get payeeName => fields['pn'];

  /// The merchant code, only if it is a real one (4 digits, not 0000).
  String? get mcc {
    final mc = fields['mc'];
    return mc != null && RegExp(r'^\d{4}$').hasMatch(mc) && mc != '0000'
        ? mc
        : null;
  }

  /// `am` in paise, if it is a valid positive amount.
  int? get amountPaise {
    final am = fields['am'];
    if (am == null || !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(am)) return null;
    final p = rupees(double.parse(am));
    return p > 0 ? p : null;
  }
}

/// Parses a UPI payment URI. Null if [raw] isn't one.
///
/// Tolerant of what real QRs contain: any key order, upper-case scheme,
/// spaces or bad percent-escapes in names.
UpiQr? parseUpi(String raw) {
  final s = raw.trim();
  if (!s.toLowerCase().startsWith('upi://pay')) return null;
  final q = s.indexOf('?');
  if (q < 0) return null;
  final fields = <String, String>{};
  for (final part in s.substring(q + 1).split('&')) {
    final eq = part.indexOf('=');
    if (eq <= 0) continue;
    // Decoded too: `%61m` is `am` to the app that opens the link.
    final key = _decode(part.substring(0, eq)).trim().toLowerCase();
    fields.putIfAbsent(key, () => _decode(part.substring(eq + 1)).trim());
  }
  return fields.containsKey('pa') ? UpiQr(fields) : null;
}

String _decode(String v) {
  try {
    return Uri.decodeQueryComponent(v);
  } on Object {
    // Bad percent-escape ("50%+Off") or broken UTF-8 ("%E2%82"): keep the
    // text as written. A printed QR must never crash the scanner.
    return v.replaceAll('+', ' ');
  }
}

/// The catalogue's entry for a store, by UPI handle first, then by name.
MerchantEntry? findMerchant(Catalogue c, {String? vpa, String? name}) {
  if (vpa != null) {
    final v = vpa.toLowerCase();
    for (final m in c.merchants) {
      for (final h in m.upiHandles) {
        final hl = h.toLowerCase();
        final isPrefix = hl.endsWith('@') || hl.endsWith('.');
        if (isPrefix ? v.startsWith(hl) : v == hl) return m;
      }
    }
  }
  if (name != null) {
    final n = _norm(name);
    if (n.isNotEmpty) {
      for (final m in c.merchants) {
        if (m.names.any((x) => _norm(x) == n)) return m;
      }
      // "SWIGGY LIMITED", "Air India Express Ltd": a known name as the first
      // whole words of the payee name; the longest such name wins.
      final byWords = _longest(c, (k) => ' $n '.startsWith(' $k '), 3);
      if (byWords != null) return byWords;
    }
  }
  if (vpa != null) {
    // "swiggy.stores@axisbank", "zomato-order@paytm": the brand as the first
    // word of the UPI ID. Matches the store's own name, not a claimed handle.
    final first = vpa
        .toLowerCase()
        .split('@')
        .first
        .split(RegExp(r'[^a-z]+'))
        .firstWhere((w) => w.isNotEmpty, orElse: () => '');
    if (first.length >= 4) {
      final byVpa = _longest(c, (k) => k.replaceAll(' ', '') == first, 4);
      if (byVpa != null) return byVpa;
    }
  }
  return null;
}

/// The merchant whose longest normalised name (at least [minLetters]
/// letters, so "M&S" never matches "M S Traders") satisfies [test].
MerchantEntry? _longest(
  Catalogue c,
  bool Function(String) test,
  int minLetters,
) {
  MerchantEntry? best;
  var bestLen = 0;
  for (final m in c.merchants) {
    for (final x in m.names) {
      final k = _norm(x);
      if (k.replaceAll(' ', '').length < minLetters || k.length <= bestLen) {
        continue;
      }
      if (test(k)) {
        best = m;
        bestLen = k.length;
      }
    }
  }
  return best;
}

/// Stores whose name starts with or contains [query], for store search.
List<MerchantEntry> searchMerchants(Catalogue c, String query) {
  final q = _norm(query);
  if (q.isEmpty) return const [];
  final starts = <MerchantEntry>[];
  final contains = <MerchantEntry>[];
  for (final m in c.merchants) {
    final names = m.names.map(_norm);
    if (names.any((n) => n.startsWith(q))) {
      starts.add(m);
    } else if (names.any((n) => n.contains(q))) {
      contains.add(m);
    }
  }
  return [...starts, ...contains];
}

String _norm(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Turns a scanned QR, or a store name typed in search, into a [Merchant].
///
/// Category, first source that works: the QR's merchant code → the
/// catalogue's merchant table → the categoriser at ≥ 0.7 confidence →
/// `other` with confidence 0, so the UI asks the user once.
///
/// Person vs merchant: a payee is a merchant if the QR carries a real merchant
/// code or the payee is a known store. Everyone else is treated as a person.
// ponytail: small shops on plain VPAs (P2PM) come out as "person". For card
// choice that is still right: NPCI blocks credit-on-UPI for P2PM too.
Merchant resolveMerchant(
  String rawQrOrQuery,
  Catalogue c, {
  Categoriser? categoriser,
}) {
  final qr = parseUpi(rawQrOrQuery);
  final name = qr == null
      ? rawQrOrQuery.trim()
      : (qr.payeeName?.isNotEmpty ?? false)
      ? qr.payeeName!
      : qr.payeeVpa!;
  final known = findMerchant(c, vpa: qr?.payeeVpa, name: name);
  final qrMcc = qr?.mcc;
  final mcc = qrMcc ?? known?.mcc;

  SpendCategory? category;
  var confidence = 0.0;
  final fromMcc = qrMcc == null ? null : c.mccCategories[qrMcc];
  if (fromMcc != null) {
    category = fromMcc;
    confidence = 0.9;
  } else if (known != null) {
    category = known.category;
    confidence = 0.95;
  } else if (categoriser != null) {
    final guess = categoriser(name);
    if (guess != null && guess.confidence >= 0.7) {
      category = guess.category;
      confidence = guess.confidence;
    }
  }

  return Merchant(
    name: known?.names.first ?? name,
    category: category ?? SpendCategory.other,
    upiId: qr?.payeeVpa,
    mcc: mcc,
    confidence: confidence,
    isPerson: qr != null && qrMcc == null && known == null,
    qrAmountPaise: qr?.amountPaise,
  );
}
