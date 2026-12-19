import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:clutch_sms_inbox/clutch_sms_inbox.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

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
  /// oldest first. At most [max], newest kept. Gmail's Promotions and Social
  /// tabs are skipped: banks' adverts would use up [max] before 180 days.
  Future<List<RawSms>> bankMail(
    String token, {
    DateTime? since,
    int max = 3000,
  }) async {
    final http = HttpClient();
    try {
      final ids = <String>[];
      String? page;
      do {
        final q = Uri.encodeQueryComponent(
          '${gmailQuery(since: since)} -category:promotions -category:social',
        );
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
      final todo = ids.take(max).toList();
      for (var i = 0; i < todo.length; i += 10) {
        for (final m in await Future.wait([
          for (final id in todo.skip(i).take(10))
            _get(http, token, '/messages/$id?format=full'),
        ])) {
          final mail = fromGmail(m);
          if (mail != null) out.add(mail);
        }
      }
      out.sort((a, b) => a.at.compareTo(b.at));
      return out;
    } finally {
      http.close();
    }
  }

  /// For the debug report: of the last year's mail with payment words, how
  /// many came from each bank-like domain, how many passed Gmail's sender
  /// check, and how many Clutch reads. Headers only (From and Gmail's check),
  /// never the subject or text. Throws [GmailAccessLost].
  Future<List<String>> probe(String token, {int max = 150}) async {
    final q = Uri.encodeQueryComponent(
      'newer_than:365d (debited OR credited OR spent OR "credit card" OR '
      'statement OR UPI OR transaction OR "card ending")',
    );
    final http = HttpClient();
    try {
      final list = await _get(http, token, '/messages?maxResults=$max&q=$q');
      final ids = [
        for (final m in (list['messages'] as List?) ?? const [])
          (m as Map)['id'] as String,
      ];
      final found = <String, (int, int, int)>{};
      var other = 0;
      for (var i = 0; i < ids.length; i += 10) {
        final batch = await Future.wait([
          for (final id in ids.skip(i).take(10))
            _get(
              http,
              token,
              '/messages/$id?format=metadata'
              '&metadataHeaders=From&metadataHeaders=Authentication-Results',
            ),
        ]);
        for (final m in batch) {
          final payload = (m['payload'] as Map?)?.cast<String, Object?>() ?? {};
          final p = mailProbe([
            for (final h in (payload['headers'] as List?) ?? const [])
              ((h as Map)['name'] as String, h['value'] as String),
          ]);
          if (p == null) {
            other++;
            continue;
          }
          final (n, pass, read) = found[p.domain] ?? (0, 0, 0);
          found[p.domain] = (
            n + 1,
            pass + (p.pass ? 1 : 0),
            read + (p.read ? 1 : 0),
          );
        }
      }
      final rows = found.entries.toList()
        ..sort((a, b) => b.value.$1.compareTo(a.value.$1));
      String line(Map<String, int> m) =>
          (m.keys.toList()..sort()).map((k) => '$k ${m[k]}').join(', ');
      final mail = await _months(
        http,
        token,
        '${gmailQuery(days: 180)} -category:promotions -category:social',
      );
      final ads = await _months(
        http,
        token,
        '${gmailQuery(days: 180)} (category:promotions OR category:social)',
      );
      final stmts = await _months(
        http,
        token,
        '${gmailQuery(days: 365)} subject:statement has:attachment filename:pdf',
      );
      return [
        'Bank mail Clutch reads (180 days) by month: ${line(mail)}',
        'Bank adverts skipped (180 days) by month: ${line(ads)}',
        'Statement mail with a PDF (12 months) by month: ${line(stmts)}',
        'Gmail check: ${ids.length} mails with payment words in the last '
            'year, $other not from a bank',
        for (final e in rows)
          '  ${e.key}: ${e.value.$1} · sender check passed ${e.value.$2} · '
              'read by Clutch ${e.value.$3}',
      ];
    } finally {
      http.close();
    }
  }

  /// How many mails [query] finds per month (at most [max], newest first).
  Future<Map<String, int>> _months(
    HttpClient http,
    String token,
    String query, {
    int max = 1000,
  }) async {
    final q = Uri.encodeQueryComponent(query);
    final ids = <String>[];
    String? page;
    do {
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
    final out = <String, int>{};
    for (var i = 0; i < ids.length; i += 10) {
      for (final m in await Future.wait([
        for (final id in ids.skip(i).take(10))
          _get(http, token, '/messages/$id?format=minimal'),
      ])) {
        final ms = int.tryParse('${m['internalDate']}');
        if (ms == null) continue;
        final d = DateTime.fromMillisecondsSinceEpoch(ms);
        final k = '${d.year}-${d.month.toString().padLeft(2, '0')}';
        out[k] = (out[k] ?? 0) + 1;
      }
    }
    return out;
  }

  /// Statement PDFs attached to checked bank mail of the last 12 months,
  /// newest first, at most [max], saved in the app's cache (deleted after
  /// reading, like a picked file). Throws [GmailAccessLost].
  Future<List<String>> statementPdfs(String token, {int max = 24}) async {
    final dir = await getTemporaryDirectory();
    final q = Uri.encodeQueryComponent(
      '${gmailQuery(days: 365)} subject:statement has:attachment filename:pdf',
    );
    final http = HttpClient();
    final out = <String>[];
    try {
      final list = await _get(http, token, '/messages?maxResults=$max&q=$q');
      for (final m in (list['messages'] as List?) ?? const []) {
        if (out.length >= max) break;
        final id = (m as Map)['id'] as String;
        final msg = await _get(http, token, '/messages/$id?format=full');
        for (final (i, aid) in statementAttachments(msg).indexed) {
          final a = await _get(http, token, '/messages/$id/attachments/$aid');
          final data = a['data'] as String?;
          if (data == null) continue;
          final bytes = base64Url.decode(base64Url.normalize(data));
          if (bytes.length > 30 << 20) continue; // same cap as a shared file
          final f = File('${dir.path}/statement-mail-$id-$i.pdf');
          await f.writeAsBytes(bytes, flush: true);
          out.add(f.path);
        }
      }
      return out;
    } finally {
      http.close();
    }
  }

  /// Attachment ids of the PDFs in a bank email that passed Gmail's sender
  /// check; empty for any other email.
  static List<String> statementAttachments(Map<String, Object?> m) {
    final payload = (m['payload'] as Map?)?.cast<String, Object?>() ?? {};
    final headers = [
      for (final h in (payload['headers'] as List?) ?? const [])
        ((h as Map)['name'] as String, h['value'] as String),
    ];
    if (mailSender(headers) == null) return const [];
    final ids = <String>[];
    void walk(Map<String, Object?> p) {
      final name = '${p['filename'] ?? ''}'.toLowerCase();
      final id = (p['body'] as Map?)?['attachmentId'] as String?;
      if (id != null &&
          (name.endsWith('.pdf') || p['mimeType'] == 'application/pdf')) {
        ids.add(id);
      }
      for (final c in (p['parts'] as List?) ?? const []) {
        walk((c as Map).cast<String, Object?>());
      }
    }

    walk(payload);
    return ids;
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
