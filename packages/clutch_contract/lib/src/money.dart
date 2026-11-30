/// Formats paise as Indian rupees with lakh/crore grouping.
///
/// formatRupees(12499900) == '₹1,24,999'
/// formatRupees(12499950, showPaise: true) == '₹1,24,999.50'
/// formatRupees(-64000) == '−₹640'
/// formatRupees(12500, signed: true) == '+₹125'
String formatRupees(
  int amountPaise, {
  bool showPaise = false,
  bool signed = false,
}) {
  final negative = amountPaise < 0;
  final abs = amountPaise.abs();
  final digits = (abs ~/ 100).toString();

  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }

  final fraction = showPaise
      ? '.${(abs % 100).toString().padLeft(2, '0')}'
      : '';
  final sign = negative ? '−' : (signed && abs > 0 ? '+' : '');
  return '$sign₹$grouped$fraction';
}

/// Rupees → paise, for literals in fakes and tests: rupees(1487) == 148700.
int rupees(num value) => (value * 100).round();
