import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../theme/clutch_theme.dart';

/// Top-level Material 3 bottom navigation bar shared by Home, Offers, Wallet,
/// and Insights. Uses outlined Material Symbols Rounded icons only.
class ClutchNavBar extends StatelessWidget {
  const ClutchNavBar({super.key, required this.currentIndex, this.onSelect});

  final int currentIndex;
  final ValueChanged<int>? onSelect;

  static const _routes = [
    Routes.home,
    Routes.offers,
    Routes.wallet,
    Routes.insights,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.hairline, width: Space.hairline),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          if (onSelect != null) {
            onSelect!(index);
            return;
          }
          if (index != currentIndex) {
            context.go(_routes[index]);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(ClutchIcons.home), label: 'Home'),
          NavigationDestination(icon: Icon(ClutchIcons.sell), label: 'Offers'),
          NavigationDestination(
            icon: Icon(ClutchIcons.accountBalanceWallet),
            label: 'Wallet',
          ),
          NavigationDestination(
            icon: Icon(ClutchIcons.barChart),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
