import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/components/gallery_screen.dart';
import 'ui/providers.dart';
import 'ui/screens/pay/pay_screen.dart';
import 'ui/theme/clutch_theme.dart';

/// Design-time entry point: FakeClutchRepository, no platform plugins,
/// runnable on Chrome via `make preview`.
void main() {
  final fixedNow = DateTime(2026, 12, 2, 19, 40);
  runApp(
    ProviderScope(
      overrides: [
        clutchRepositoryProvider.overrideWithValue(
          FakeClutchRepository(now: fixedNow),
        ),
        clockProvider.overrideWithValue(() => fixedNow),
      ],
      child: const ClutchPreviewApp(),
    ),
  );
}

class ClutchPreviewApp extends StatefulWidget {
  const ClutchPreviewApp({super.key});

  @override
  State<ClutchPreviewApp> createState() => _ClutchPreviewAppState();
}

class _ClutchPreviewAppState extends State<ClutchPreviewApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  late final GoRouter _router = GoRouter(
    initialLocation: '/pay',
    routes: [
      GoRoute(
        path: '/gallery',
        builder: (context, state) => GalleryScreen(
          isDark: _themeMode == ThemeMode.dark,
          onToggleTheme: _toggleTheme,
          onOpenPay: () => context.go('/pay'),
        ),
      ),
      GoRoute(
        path: '/pay',
        builder: (context, state) =>
            PayScreen(onOpenGallery: () => context.go('/gallery')),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const _ComingSoonScreen(title: 'Home'),
      ),
      GoRoute(
        path: '/bank-change/:id',
        builder: (context, state) =>
            const _ComingSoonScreen(title: 'Bank change'),
      ),
      GoRoute(
        path: '/cards/add',
        builder: (context, state) => const _ComingSoonScreen(title: 'Add card'),
      ),
      GoRoute(
        path: '/cards/:id',
        builder: (context, state) =>
            const _ComingSoonScreen(title: 'Card detail'),
      ),
      GoRoute(
        path: '/offers',
        builder: (context, state) => const _ComingSoonScreen(title: 'Offers'),
      ),
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const _ComingSoonScreen(title: 'Wallet'),
      ),
      GoRoute(
        path: '/insights',
        builder: (context, state) => const _ComingSoonScreen(title: 'Insights'),
      ),
      GoRoute(
        path: '/alerts',
        builder: (context, state) => const _ComingSoonScreen(title: 'Alerts'),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const _ComingSoonScreen(title: 'Settings'),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) =>
            const _ComingSoonScreen(title: 'Onboarding'),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Clutch Preview',
      debugShowCheckedModeBanner: false,
      theme: ClutchTheme.light,
      darkTheme: ClutchTheme.dark,
      themeMode: _themeMode,
      routerConfig: _router,
    );
  }
}

class _ComingSoonScreen extends StatelessWidget {
  const _ComingSoonScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(Space.screen),
        child: Text(
          '$title is next in the build order.',
          style: context.type.body,
        ),
      ),
    );
  }
}
