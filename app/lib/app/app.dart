import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../ui/components/app_lock_gate.dart';
import '../ui/theme/clutch_theme.dart';

/// Root widget for the real app, with Antigravity's theme and app lock gate.
class ClutchApp extends StatelessWidget {
  const ClutchApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Clutch',
    theme: ClutchTheme.light,
    darkTheme: ClutchTheme.dark,
    routerConfig: router,
    builder: (context, child) =>
        AppLockGate(child: child ?? const SizedBox.shrink()),
  );
}
