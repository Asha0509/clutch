import 'package:flutter/services.dart';

const _ch = MethodChannel('clutch/sms_inbox');

/// READ_SMS granted. Null without the Android side (tests, web preview).
Future<bool?> smsReadGranted() async {
  try {
    return await _ch.invokeMethod<bool>('granted');
  } on Object {
    return null;
  }
}

/// Inbox messages from letter senders (banks, not people) since [since].
/// Empty without READ_SMS.
Future<List<Map<Object?, Object?>>> readSmsInbox(DateTime since) async {
  final rows = await _ch.invokeListMethod<Map<Object?, Object?>>('inbox', {
    'since': since.millisecondsSinceEpoch,
  });
  return rows ?? const [];
}

/// Google's pass for gmail.readonly if the user already allowed it, else
/// null. Never shows Google's screen, so it works in the background.
Future<String?> gmailTokenSilent() async {
  try {
    return await _ch.invokeMethod<String>('gmailToken');
  } on Object {
    return null;
  }
}
