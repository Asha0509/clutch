import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:clutch_sms_inbox/clutch_sms_inbox.dart';
import 'package:flutter/services.dart';

import 'sms.dart';

/// Gmail is not connected, or Google took the permission back.
class GmailAccessLost implements Exception {}

/// Bank emails from Gmail, read on the phone (docs/gmail-plan.md). Google's
/// own authorization screen gives a short-lived pass; it stays in memory and
/// nothing of the email but the parsed fields is kept. Tests pass a subclass.
class GmailSource {
  const GmailSource();

  static const _ch = MethodChannel('clutch/app');
  static const _api = 'https://gmail.googleapis.com/gmail/v1/users/me';

  /// Google's pass for gmail.readonly. [interactive] may show Google's
  /// screen; otherwise null when the user would have to be asked.
  Future<String?> token({required bool interactive}) async {
    try {
      return await _ch.invokeMethod<String>('gmailToken', {
        'interactive': interactive,
      });
    } on MissingPluginException {
      // WorkManager's engine has no Activity: the plugin's silent pass.
      return interactive ? null : gmailTokenSilent();
    }
  }

  /// Takes the permission back at Google. Best effort: offline it lapses.
  Future<void> revoke(String token) async {
    final http = HttpClient();
    try {
      final req = await http.postUrl(
        Uri.parse('https://oauth2.googleapis.com/revoke'),
      );
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      req.write('token=${Uri.encodeQueryComponent(token)}');
      await (await req.close().timeout(const Duration(seconds: 20)))
          .drain<void>();
    } on Object {
      // offline
    } finally {
      http.close();
    }
  }

  /// Bank emails that passed Gmail's sender check, as SMS-like messages,
  /// oldest first. At most [max], newest kept.
  Future<List<RawSms>> bankMail(
    String token, {
    DateTime? since,
    int max = 400,
  }) async {
    final http = HttpClient();
    try {
      final ids = <String>[];
      String? page;
      do {
        final q = Uri.encodeQueryComponent(gmailQuery(since: since));
        final list = await _get(
          http,
          token,
          '/messages?maxResults=100&q=$q${page == null ? '' : '&pageToken=$page'}',
        );
        for (final m in (list['messages'] as List?) ?? const []) {
          ids.add((m as Map)['id'] as String);
        }
        page = list['nextPageToken'] as String?;
      } while (page != null && ids.length < max);
      final out = <RawSms>[];
      for (final id in ids.take(max)) {
        final m = await _get(http, token, '/messages/$id?format=full');
        final mail = fromGmail(m);
        if (mail != null) out.add(mail);
      }
      out.sort((a, b) => a.at.compareTo(b.at));
      return out;
    } finally {
      http.close();
    }
  }

  Future<Map<String, Object?>> _get(
    HttpClient http,
    String token,
    String path,
  ) async {
    final req = await http.getUrl(Uri.parse('$_api$path'));
    req.headers.set('Authorization', 'Bearer $token');
    final res = await req.close().timeout(const Duration(seconds: 20));
    if (res.statusCode == 401 || res.statusCode == 403) {
      await res.drain<void>();
      throw GmailAccessLost();
    }
    if (res.statusCode != 200) {
      await res.drain<void>();
      throw HttpException('Gmail answered ${res.statusCode}');
    }
    return jsonDecode(await res.transform(utf8.decoder).join())
        as Map<String, Object?>;
  }

  /// One Gmail API message → a bank message, or null if it isn't one we
  /// trust. The subject and the start of the text: the alert sentence comes
  /// first, footers carry offers with amounts of their own.
  static RawSms? fromGmail(Map<String, Object?> m) {
    final payload = (m['payload'] as Map?)?.cast<String, Object?>() ?? {};
    final headers = [
      for (final h in (payload['headers'] as List?) ?? const [])
        ((h as Map)['name'] as String, h['value'] as String),
    ];
    final sender = mailSender(headers);
    if (sender == null) return null;
    final subject =
        headers.where((h) => h.$1.toLowerCase() == 'subject').firstOrNull?.$2 ??
        '';
    var text = mailText('$subject. ${_body(payload)}');
    if (text.length > 600) text = text.substring(0, 600);
    final ms = int.tryParse('${m['internalDate']}');
    if (ms == null) return null;
    return RawSms(sender, text, DateTime.fromMillisecondsSinceEpoch(ms));
  }

  /// text/plain if it has the details, else text/html.
  static String _body(Map<String, Object?> part) {
    final texts = <String, String>{};
    void walk(Map<String, Object?> p) {
      final type = '${p['mimeType']}';
      final data = (p['body'] as Map?)?['data'] as String?;
      if (data != null && type.startsWith('text/')) {
        texts.putIfAbsent(
          type,
          () => utf8.decode(
            base64Url.decode(base64Url.normalize(data)),
            allowMalformed: true,
          ),
        );
      }
      for (final c in (p['parts'] as List?) ?? const []) {
        walk((c as Map).cast<String, Object?>());
      }
    }

    walk(part);
    // Some banks' plain part is only "view this in a browser".
    final plain = texts['text/plain'];
    if (plain != null && RegExp(r'\d').hasMatch(plain)) return plain;
    return texts['text/html'] ?? plain ?? '';
  }
}
