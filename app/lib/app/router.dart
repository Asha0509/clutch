import 'package:clutch_engine/clutch_engine.dart';
import 'package:go_router/go_router.dart';

import '../ui/screens/alerts/alerts_screen.dart';
import '../ui/screens/alerts/bank_change_screen.dart';
import '../ui/screens/cards/card_detail_screen.dart';
import '../ui/screens/cards/renewal_decision_screen.dart';
import '../ui/screens/home/home_screen.dart';
import '../ui/screens/insights/insights_screen.dart';
import '../ui/screens/offers/offer_detail_screen.dart';
import '../ui/screens/offers/offers_screen.dart';
import '../ui/screens/onboarding/onboarding_screen.dart';
import '../ui/screens/pay/pay_screen.dart';
import '../ui/screens/scan/scan_screen.dart';
import '../ui/screens/settings/settings_screen.dart';
import '../ui/screens/spends/spends_screen.dart';
import '../ui/screens/spends/transactions_screen.dart';
import '../ui/screens/stores/store_search_screen.dart';
import '../ui/screens/wallet/wallet_screen.dart';

/// Every location the app deep-links to (alerts, notifications, widget taps).
abstract final class Routes {
  static const home = '/';
  static const onboarding = '/onboarding';
  static const scan = '/scan';
  static const pay = '/pay';
  static const stores = '/stores';
  static const offers = '/offers';
  static const wallet = '/wallet';
  static const insights = '/insights';
  static const alerts = '/alerts';
  static const settings = '/settings';
  static const spends = '/spends';
  static const transactions = '/transactions';
  static const cards = '/cards';
  static String card(String id) => '/cards/$id';
  static String renewal(String id) => '/cards/$id/renewal';
  static String offer(String id) => '/offers/$id';
  static String bankChange(String id) => '/bank-change/$id';
}

/// The real app's routes: Antigravity's screens, real data via the repository.
GoRouter buildRouter({String? initialLocation}) => GoRouter(
  initialLocation: initialLocation ?? Routes.home,
  // Not the "route" another app can put in the launch.
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
    GoRoute(
      path: Routes.onboarding,
      builder: (_, _) => const OnboardingScreen(),
    ),
    GoRoute(path: Routes.scan, builder: (_, _) => const ScanScreen()),
    GoRoute(
      path: Routes.pay,
      // Scan passes the resolved Merchant as `extra`; a QR amount pre-fills Pay.
      // Store search (Shopping online) passes `?channel=online`.
      builder: (context, state) {
        final merchant = state.extra is Merchant
            ? state.extra! as Merchant
            : null;
        final channelParam = state.uri.queryParameters['channel'];
        final initialChannel = merchant?.upiId != null
            ? PayChannel.upiQr
            : channelParam == 'online'
            ? PayChannel.online
            : PayChannel.cardTap;
        return PayScreen(
          initialMerchant: merchant,
          initialAmountPaise: merchant?.qrAmountPaise ?? 0,
          initialChannel: initialChannel,
        );
      },
    ),
    GoRoute(
      path: Routes.stores,
      builder: (context, _) => StoreSearchScreen(
        onSelected: (m) => context.go('${Routes.pay}?channel=online', extra: m),
      ),
    ),
    GoRoute(path: Routes.offers, builder: (_, _) => const OffersScreen()),
    GoRoute(
      path: '/offers/:id',
      builder: (_, state) => OfferDetailScreen(
        offerId: state.pathParameters['id']!,
        initialOffer: state.extra is OfferSummary
            ? state.extra! as OfferSummary
            : null,
      ),
    ),
    GoRoute(path: Routes.wallet, builder: (_, _) => const WalletScreen()),
    // SPEC nav: Cards is the wallet list; card detail stays at /cards/:id.
    GoRoute(path: Routes.cards, builder: (_, _) => const WalletScreen()),
    GoRoute(path: Routes.spends, builder: (_, _) => const SpendsScreen()),
    GoRoute(
      path: Routes.transactions,
      builder: (_, _) => const TransactionsScreen(),
    ),
    GoRoute(path: Routes.insights, builder: (_, _) => const InsightsScreen()),
    GoRoute(path: Routes.alerts, builder: (_, _) => const AlertsScreen()),
    GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
    GoRoute(
      path: '/cards/:id',
      builder: (_, state) =>
          CardDetailScreen(cardId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/cards/:id/renewal',
      builder: (_, state) =>
          RenewalDecisionScreen(cardId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/bank-change/:id',
      builder: (_, state) =>
          BankChangeScreen(changeId: state.pathParameters['id']!),
    ),
  ],
);
