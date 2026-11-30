import 'package:clutch_engine/clutch_engine.dart';
import 'package:url_launcher/url_launcher.dart';

/// `upi://pay?pa=..&pn=..&am=..&cu=INR`, percent-encoded by hand: some UPI
/// apps read '+' literally, so spaces must be %20.
Uri upiPayUri(Merchant m, {int? amountPaise}) {
  final q = <String, String>{
    'pa': m.upiId!,
    'pn': m.name,
    if (m.mcc != null) 'mc': m.mcc!,
    if (amountPaise != null)
      'am':
          '${amountPaise ~/ 100}.${(amountPaise % 100).toString().padLeft(2, '0')}',
    'cu': 'INR',
  };
  final query = q.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');
  return Uri.parse('upi://pay?$query');
}

/// Opens the user's UPI app with the payee (and amount) filled in.
/// Clutch never moves money: the user confirms inside their UPI app.
///
/// Returns false if no UPI app could take the intent. Some apps reject an
/// unsigned merchant intent that carries an amount; the caller can retry with
/// [withAmount] false and show the UPI ID to copy (see docs/upi-handoff.md).
Future<bool> openUpiApp(
  Merchant m,
  int amountPaise, {
  bool withAmount = true,
}) async {
  if (m.upiId == null) return false;
  final uri = upiPayUri(m, amountPaise: withAmount ? amountPaise : null);
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}
