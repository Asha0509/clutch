import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'data/platform/error_log.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Recent errors go into the shareable debug report (Settings).
  FlutterError.onError = (d) {
    FlutterError.presentError(d);
    ErrorLog.add(d.exception, d.stack);
  };
  PlatformDispatcher.instance.onError = (e, s) {
    ErrorLog.add(e, s);
    return false;
  };
  final app = await bootstrap();
  runApp(
    ProviderScope(
      overrides: app.overrides,
      child: ClutchApp(router: app.router),
    ),
  );
}
