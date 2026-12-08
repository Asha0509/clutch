import 'package:clutch_engine/clutch_engine.dart';
import 'package:url_launcher/url_launcher.dart';

/// The `upi://pay` link for the user's UPI app.
///
/// With the [scannedQr] the shop's own details are kept: its order reference
/// (`tr`) is how a billing machine knows this payment is for that bill.
/// - No [amountPaise], or the QR's own amount: the QR exactly as printed, so a
///   signed QR stays valid.
/// - The QR has no amount: its fields plus ours. `sign` and `mode` go, because
///   the signature doesn't cover the amount we added.
/// - A different amount from the QR's: a plain payment to the same payee. It no
///   longer matches that bill.
Uri upiPayUri(Merchant m, {int? amountPaise, String? scannedQr}) {
  final qr = scannedQr == null ? null : parseUpi(scannedQr);
  if (qr != null && (amountPaise == null || amountPaise == qr.amountPaise)) {
    return Uri.parse(scannedQr!.trim());
  }
  final payee = qr != null && qr.amountPaise == null
      ? ({...qr.fields}..removeWhere(
          (k, _) => const {'am', 'cu', 'sign', 'mode'}.contains(k),
        ))
      : {
          'pa': m.upiId!,
          'pn': qr?.payeeName ?? m.name,
          'mc': ?(qr == null ? m.mcc : qr.mcc),
        };
  final q = <String, String>{
    ...payee,
    if (amountPaise != null)
      'am':
          '${amountPaise ~/ 100}.${(amountPaise % 100).toString().padLeft(2, '0')}',
    'cu': 'INR',
  };
  // Percent-encoded by hand: some UPI apps read '+' literally.
  final query = q.entries
      .map(
        (e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&');
  return Uri.parse('upi://pay?$query');
}

/// Opens the user's UPI app. Clutch never moves money: the user confirms there.
/// False if no app took it. An app that opens and then refuses can't be seen
/// from here (see docs/upi-handoff.md).
Future<bool> openUpi(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}
