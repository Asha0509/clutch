import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';

/// Interactive demo: the real app (engine, catalogue, screens) on a sample
/// wallet held in memory. `make demo` or `make demo-apk`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await bootstrap(demo: true);
  runApp(
    ProviderScope(
      overrides: app.overrides,
      child: ClutchApp(router: app.router),
    ),
  );
}
