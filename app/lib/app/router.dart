import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Every location the app deep-links to (alerts, notifications, widget taps).
abstract final class Routes {
  static const home = '/';
  static const scan = '/scan';
  static const pay = '/pay';
  static const stores = '/stores';
  static const offers = '/offers';
  static const wallet = '/wallet';
  static const insights = '/insights';
  static const alerts = '/alerts';
  static const settings = '/settings';
  static String card(String id) => '/cards/$id';
  static String renewal(String id) => '/cards/$id/renewal';
  static String bankChange(String id) => '/bank-change/$id';
  static String offer(String id) => '/offers/$id';
}

// TODO(ui): swap each _Pending for Antigravity's screen as it lands on ui/main
// (wiring only: no layout here).
GoRouter buildRouter({String? initialLocation}) => GoRouter(
  initialLocation: initialLocation ?? Routes.home,
  routes: [
    _page(Routes.home, 'Home'),
    _page(Routes.scan, 'Scan'),
    _page(Routes.pay, 'Pay'),
    _page(Routes.stores, 'Store search'),
    _page(Routes.offers, 'Offers'),
    _page('/offers/:id', 'Offer detail'),
    _page(Routes.wallet, 'Wallet'),
    _page(Routes.insights, 'Insights'),
    _page(Routes.alerts, 'Alerts'),
    _page(Routes.settings, 'Profile & settings'),
    _page('/cards/:id', 'Card detail'),
    _page('/cards/:id/renewal', 'Renewal decision'),
    _page('/bank-change/:id', 'Bank change'),
  ],
);

GoRoute _page(String path, String name) => GoRoute(
  path: path,
  builder: (context, state) => _Pending(name, state.uri.toString()),
);

class _Pending extends StatelessWidget {
  const _Pending(this.name, this.location);
  final String name;
  final String location;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('$name\n$location')));
}
