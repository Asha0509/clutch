import 'dart:async';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter/services.dart';

/// `clutch/app` in MainActivity.kt: how the app was opened (Quick Settings
/// tile, Share → Clutch), the PDF picker, the app version and Accessibility
/// settings.
class AppEntry {
  const AppEntry();

  static const _ch = MethodChannel('clutch/app');
  static final StreamController<Map<String, String>> _launches =
      StreamController.broadcast(
        onListen: () => _ch.setMethodCallHandler((call) async {
          if (call.method == 'launch') {
            _launches.add(Map<String, String>.from(call.arguments as Map));
          }
        }),
      );

  /// The launch that started the app, once.
  Future<Map<String, String>?> takeLaunch() async {
    final m = await _call<Map<Object?, Object?>>('takeLaunch');
    return m == null ? null : Map<String, String>.from(m);
  }

  /// Launches while the app is running (tile tapped, something shared).
  Stream<Map<String, String>> get launches => _launches.stream;

  /// A statement PDF copied into the app's private cache, or null.
  Future<String?> pickPdf() => _call<String>('pickPdf');

  /// Like [pickPdf], several at once.
  Future<List<String>> pickPdfs() async =>
      (await _call<List<Object?>>('pickPdfs'))?.cast<String>() ?? const [];

  /// An image copied into the app's private cache (scan from gallery), or null.
  Future<String?> pickImage() => _call<String>('pickImage');
  Future<String?> version() => _call<String>('version');

  /// Screenshot blocking (FLAG_SECURE), off when the user allows screenshots.
  Future<bool?> screenshotsAllowed() => _call<bool>('screenshotsAllowed');
  Future<void> setScreenshotsAllowed(bool allowed) =>
      _call<void>('setScreenshotsAllowed', {'allowed': allowed});

  /// Milliseconds since the phone started, whatever its clock says.
  Future<int?> uptime() => _call<int>('uptime');

  /// The PDF's text. Throws [FormatException] on a wrong or missing password,
  /// [StateError] if it can't be read.
  Future<String> pdfText(String path, {String? password}) async {
    try {
      return (await _ch.invokeMethod<String>('pdfText', {
        'path': path,
        'password': password,
      }))!;
    } on PlatformException catch (e) {
      if (e.code == 'password') throw const FormatException('password');
      throw StateError(
        'Could not read this PDF (${e.code} ${e.message ?? ''})',
      );
    }
  }

  Future<void> deletePdf(String path) =>
      _call<void>('deletePdf', {'path': path});

  /// Cached statements and photos, and the checkout helper's card hints.
  Future<void> clearFiles() => _call<void>('clearFiles');
  Future<void> openAccessibility() => _call<void>('openAccessibility');

  /// Checkout helper: whether the Accessibility service is on, and per-app
  /// toggles. Null without the Android side.
  Future<CheckoutHelperStatus?> checkout() async {
    final m = await _call<Map<Object?, Object?>>('checkout');
    if (m == null) return null;
    return CheckoutHelperStatus(
      available: m['available'] as bool? ?? true,
      serviceOn: m['serviceOn']! as bool,
      apps: [
        for (final a in (m['apps']! as List).cast<Map<Object?, Object?>>())
          CheckoutApp(
            packageName: a['pkg']! as String,
            label: a['label']! as String,
            enabled: a['enabled']! as bool,
          ),
      ],
    );
  }

  Future<void> setCheckoutApp(String pkg, bool enabled) =>
      _call<void>('setCheckoutApp', {'pkg': pkg, 'enabled': enabled});

  /// Store label ("Amazon") → bubble line ("Usually best here: …").
  Future<void> checkoutHints(Map<String, String> hints) =>
      _call<void>('checkoutHints', hints);

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on Object {
      return null; // web preview, tests
    }
  }
}

/// Where a launch lands: the tile and shared text go to Shop online (with the
/// store and amount when found), a shared PDF to the statement import.
String? routeForLaunch(Map<String, String> launch, Catalogue c) {
  final route = launch['route'];
  // Any app can start Clutch with a route: only the one our tile and bubble use.
  if (route != null) {
    return Uri.tryParse(route)?.path == '/stores' ? route : null;
  }
  if (launch.containsKey('pdf')) return '/settings?statement=shared';
  final text = launch['text'];
  if (text == null) return null;
  final r = parseShared(text, c);
  return Uri(
    path: '/stores',
    queryParameters: {
      if (r.store != null) 'q': r.store!.names.first,
      if (r.amountPaise != null) 'amount': '${r.amountPaise! ~/ 100}',
    },
  ).toString();
}
