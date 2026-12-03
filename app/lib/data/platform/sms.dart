import 'dart:async';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter/services.dart';

class RawSms {
  const RawSms(this.sender, this.body, this.at);
  final String sender;
  final String body;
  final DateTime at;
}

/// The phone's SMS inbox (Android, `clutch/sms` in MainActivity.kt).
/// Tests pass a subclass with canned messages.
class SmsSource {
  const SmsSource();

  static const _ch = MethodChannel('clutch/sms');

  static final StreamController<void> _arrived = StreamController.broadcast(
    onListen: () => _ch.setMethodCallHandler((call) async {
      if (call.method == 'arrived') _arrived.add(null);
    }),
  );

  /// A bank SMS just arrived (while the app process is alive).
  Stream<void> get arrivals => _arrived.stream;

  Future<SmsAccess> status() async => _access(await _call<String>('status'));

  /// Shows the system dialog when Android allows it.
  Future<SmsAccess> request() async => _access(await _call<String>('request'));

  /// Messages from letter sender IDs (never phone numbers) since [since],
  /// oldest first.
  Future<List<RawSms>> inbox(DateTime since) async {
    final rows =
        await _call<List<Object?>>('inbox', {
          'since': since.millisecondsSinceEpoch,
        }) ??
        const [];
    return [
      for (final r in rows.cast<Map<Object?, Object?>>())
        RawSms(
          r['sender']! as String,
          r['body']! as String,
          DateTime.fromMillisecondsSinceEpoch(r['at']! as int),
        ),
    ];
  }

  /// App info, where "Allow restricted settings" lives (⋮ menu).
  Future<void> openAppSettings() => _call<void>('openSettings');

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on Object {
      return null; // no platform side: web preview, tests
    }
  }

  static SmsAccess _access(String? s) => switch (s) {
    'granted' => SmsAccess.granted,
    'denied' => SmsAccess.denied,
    'restricted' => SmsAccess.restricted,
    _ => SmsAccess.notAsked,
  };
}

/// No inbox (the demo, which must never read the user's real SMS).
class NoSms extends SmsSource {
  const NoSms();

  @override
  Future<SmsAccess> status() async => SmsAccess.notAsked;

  @override
  Future<SmsAccess> request() async => SmsAccess.denied;

  @override
  Future<List<RawSms>> inbox(DateTime since) async => const [];

  @override
  Future<void> openAppSettings() async {}

  @override
  Stream<void> get arrivals => const Stream.empty();
}
