import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Root widget for the real app. Theme comes from the UI once it lands.
class ClutchApp extends StatelessWidget {
  const ClutchApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(title: 'Clutch', routerConfig: router);
}
