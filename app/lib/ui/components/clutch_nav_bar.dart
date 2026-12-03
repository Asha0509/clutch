import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../theme/clutch_theme.dart';

/// Top-level Material 3 bottom navigation bar per SPEC §5:
/// Home · Spends · [Scan] · Cards · Insights.
/// Uses outlined Material Symbols Rounded icons only.
class ClutchNavBar extends StatelessWidget {
  const ClutchNavBar({super.key, required this.currentIndex, this.onSelect});

  /// 0 = Home, 1 = Spends, 2 = Scan, 3 = Cards, 4 = Insights.
  final int currentIndex;
  final ValueChanged<int>? onSelect;

  // TODO(issue #6): Replace '/spends' literal with Routes.spends once added to
  // app/lib/app/router.dart.
  static const routes = [
    Routes.home,
    '/spends',
    Routes.scan,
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
          if (index == 2) {
            context.push(Routes.scan);
            return;
          }
          if (index != currentIndex) {
            context.go(routes[index]);
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(ClutchIcons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(ClutchIcons.barChart),
            label: 'Spends',
          ),
          NavigationDestination(
            icon: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.item,
                vertical: Space.xs,
              ),
              decoration: BoxDecoration(
                color: colors.brandOrange,
                borderRadius: BorderRadius.circular(Radii.full),
              ),
              child: Icon(
                ClutchIcons.qrCodeScanner,
                color: colors.onBrandOrange,
              ),
            ),
            label: 'Scan',
          ),
          const NavigationDestination(
            icon: Icon(ClutchIcons.creditCard),
            label: 'Cards',
          ),
          const NavigationDestination(
            icon: Icon(ClutchIcons.sell),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
