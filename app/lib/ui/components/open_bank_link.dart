import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a bank/source [url] via [ClutchRepository.openLink]. If the platform
/// cannot open it (returns false or throws), copies the URL to the clipboard
/// and shows a confirmation SnackBar.
Future<void> openBankLink(
  BuildContext context,
  ClutchRepository repo,
  Uri url,
) async {
  var opened = false;
  try {
    opened = await repo.openLink(url);
  } catch (_) {
    opened = false;
  }
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: url.toString()));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('Copied link: $url')));
}
