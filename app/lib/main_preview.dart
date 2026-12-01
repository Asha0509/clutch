import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'ui/components/gallery_screen.dart';
import 'ui/providers.dart';
import 'ui/screens/cards/card_detail_screen.dart';
import 'ui/screens/cards/renewal_decision_screen.dart';
import 'ui/screens/home/home_screen.dart';
import 'ui/screens/pay/pay_screen.dart';
import 'ui/screens/scan/scan_screen.dart';
import 'ui/screens/stores/store_search_screen.dart';
import 'ui/screens/wallet/wallet_screen.dart';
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
  static const _previewMerchant = Merchant(
    name: 'Croma',
    category: SpendCategory.electronics,
    mcc: '5732',
    confidence: 0.98,
  );

  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  late final GoRouter _router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: '/gallery',
        builder: (context, state) => GalleryScreen(
          isDark: _themeMode == ThemeMode.dark,
          onToggleTheme: _toggleTheme,
          onOpenPay: () => context.go(Routes.pay),
        ),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.scan,
        builder: (context, state) => const ScanScreen(useStubCamera: true),
      ),
      GoRoute(
        path: Routes.pay,
        builder: (context, state) {
          final extra = state.extra is Merchant
              ? state.extra! as Merchant
              : null;
          return PayScreen(
            initialMerchant: extra ?? _previewMerchant,
            initialAmountPaise: extra?.qrAmountPaise ?? rupees(24999),
            initialChannel: extra?.upiId != null
                ? PayChannel.upiQr
                : PayChannel.cardTap,
            onOpenGallery: () => context.go('/gallery'),
          );
        },
      ),
      GoRoute(
        path: Routes.stores,
        builder: (context, state) => const StoreSearchScreen(),
      ),
      GoRoute(
        path: Routes.offers,
        builder: (context, state) => const _ComingSoonScreen(title: 'Offers'),
      ),
      GoRoute(
        path: '/offers/:id',
        builder: (context, state) =>
            const _ComingSoonScreen(title: 'Offer detail'),
      ),
      GoRoute(
        path: Routes.wallet,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: Routes.insights,
        builder: (context, state) => const _ComingSoonScreen(title: 'Insights'),
      ),
      GoRoute(
        path: Routes.alerts,
        builder: (context, state) => const _ComingSoonScreen(title: 'Alerts'),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const _ComingSoonScreen(title: 'Settings'),
      ),
      GoRoute(
        path: '/cards/:id',
        builder: (context, state) =>
            CardDetailScreen(cardId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/cards/:id/renewal',
        builder: (context, state) =>
            RenewalDecisionScreen(cardId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/bank-change/:id',
        builder: (context, state) =>
            const _ComingSoonScreen(title: 'Bank change'),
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
