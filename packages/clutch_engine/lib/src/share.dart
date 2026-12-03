import 'package:clutch_contract/clutch_contract.dart';

/// "Share → Clutch" from a shopping app: the store (from a link's domain or a
/// known store name in the text) and the first rupee amount, if any.
({MerchantEntry? store, int? amountPaise}) parseShared(
  String text,
  Catalogue c,
) {
  final lower = text.toLowerCase();
  MerchantEntry? store;
  final host = RegExp(
    r'https?://(?:www\.|m\.)?([a-z0-9.-]+)',
  ).firstMatch(lower);
  final key = (String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (host != null) {
    final h = key(host[1]!.split('.').first); // amazon.in → amazon
    store = c.merchants
        .where((m) => key(m.id) == h || m.names.any((n) => key(n) == h))
        .firstOrNull;
  }
  store ??= c.merchants
      .where(
        (m) => m.names.any(
          (n) =>
              RegExp('\\b${RegExp.escape(n.toLowerCase())}\\b').hasMatch(lower),
        ),
      )
      .firstOrNull;
  final amount = RegExp(
    r'(?:₹|rs\.?|inr)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  ).firstMatch(text);
  final v = amount == null
      ? null
      : double.tryParse(amount[1]!.replaceAll(',', ''));
  return (store: store, amountPaise: v == null ? null : (v * 100).round());
}
