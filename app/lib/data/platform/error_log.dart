import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Recent errors on this phone, redacted, for the shareable debug report.
/// Nothing leaves the phone unless the user shares the report.
class ErrorLog {
  static const _keep = 30;

  static Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/errors.log');

  /// Digit runs (amounts, card numbers, phone numbers) and UPI IDs are masked.
  static String redact(String s) => s
      .replaceAll(RegExp(r'[\w.\-]+@[\w.\-]+'), '<id>')
      .replaceAll(RegExp(r'\d{1,3}(?:,\d{2,3})+|\d{3,}'), '###')
      .replaceAll(
        RegExp(r'(₹|rs\.?|inr)\s*[\d.]+', caseSensitive: false),
        '₹#',
      );

  static Future<void> add(Object error, StackTrace? stack) async {
    try {
      final f = await _file();
      final top = (stack?.toString().split('\n') ?? const <String>[])
          .where((l) => l.contains('package:clutch'))
          .take(3)
          .map((l) => l.trim())
          .join(' | ');
      // A FormatException quotes the text it couldn't read.
      final what = error is FormatException ? error.message : '$error';
      final line = redact(
        '${DateTime.now().toIso8601String().substring(0, 16)} '
        '${error.runtimeType}: $what ${top.isEmpty ? '' : '@ $top'}',
      ).replaceAll('\n', ' ');
      final lines = await f.exists() ? await f.readAsLines() : <String>[];
      lines.add(line.length > 400 ? line.substring(0, 400) : line);
      await f.writeAsString(
        lines.skip(lines.length > _keep ? lines.length - _keep : 0).join('\n'),
      );
    } on Object {
      // logging must never crash the app
    }
  }

  static Future<void> clear() async {
    try {
      final f = await _file();
      if (await f.exists()) await f.delete();
    } on Object {
      // nothing to clear
    }
  }

  static Future<List<String>> recent() async {
    try {
      final f = await _file();
      return await f.exists() ? await f.readAsLines() : const [];
    } on Object {
      return const [];
    }
  }
}
