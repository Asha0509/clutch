import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'ui/components/gallery_screen.dart';
import 'ui/providers.dart';
import 'ui/screens/alerts/alerts_screen.dart';
import 'ui/screens/alerts/bank_change_screen.dart';
import 'ui/screens/cards/card_detail_screen.dart';
import 'ui/screens/cards/renewal_decision_screen.dart';
import 'ui/screens/home/home_screen.dart';
import 'ui/screens/insights/insights_screen.dart';
import 'ui/screens/offers/offer_detail_screen.dart';
import 'ui/screens/offers/offers_screen.dart';
import 'ui/screens/onboarding/onboarding_screen.dart';
import 'ui/screens/pay/pay_screen.dart';
import 'ui/screens/scan/scan_screen.dart';
import 'ui/screens/settings/settings_screen.dart';
import 'ui/screens/spends/spends_screen.dart';
import 'ui/screens/spends/transactions_screen.dart';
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
          FakeClutchRepository(now: fixedNow, withPendingPayment: true),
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
        path: Routes.spends,
        builder: (context, state) => const SpendsScreen(),
      ),
      GoRoute(
        path: Routes.transactions,
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: Routes.cards,
        builder: (context, state) => const WalletScreen(),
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
          final channelParam = state.uri.queryParameters['channel'];
          final initialChannel = extra?.upiId != null
              ? PayChannel.upiQr
              : channelParam == 'online'
              ? PayChannel.online
              : PayChannel.cardTap;
          return PayScreen(
            initialMerchant: extra ?? _previewMerchant,
            initialAmountPaise: extra?.qrAmountPaise ?? rupees(24999),
            initialChannel: initialChannel,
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
        builder: (context, state) => const OffersScreen(),
      ),
      GoRoute(
        path: '/offers/:id',
        builder: (context, state) => OfferDetailScreen(
          offerId: state.pathParameters['id']!,
          initialOffer: state.extra is OfferSummary
              ? state.extra! as OfferSummary
              : null,
        ),
      ),
      GoRoute(
        path: Routes.wallet,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: Routes.insights,
        builder: (context, state) => const InsightsScreen(),
      ),
      GoRoute(
        path: Routes.alerts,
        builder: (context, state) => const AlertsScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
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
            BankChangeScreen(changeId: state.pathParameters['id']!),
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
