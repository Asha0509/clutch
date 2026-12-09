import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../providers.dart';
import '../theme/clutch_theme.dart';

/// Top-level Material 3 bottom navigation bar per SPEC §5:
/// Home · Spends · [Scan] · Cards · Insights.
/// Also listens to [confirmationsProvider] app-wide and shows a 4s toast
/// whenever a bank SMS confirms a payment.
class ClutchNavBar extends ConsumerWidget {
  const ClutchNavBar({super.key, required this.currentIndex, this.onSelect});

  /// 0 = Home, 1 = Spends, 2 = Scan, 3 = Cards, 4 = Insights.
  final int currentIndex;
  final ValueChanged<int>? onSelect;

  static const routes = [
    Routes.home,
    Routes.spends,
    Routes.scan,
    Routes.cards,
    Routes.insights,
  ];

  void _showConfirmationToast(
    BuildContext context,
    PaymentConfirmation confirmation,
  ) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final colors = context.colors;
    final type = context.type;
    final headline =
        confirmation.followedSuggestion && confirmation.savedPaise > 0
        ? 'Paid with ${confirmation.methodLabel} · +${formatRupees(confirmation.savedPaise)} est. saved'
        : 'Paid with ${confirmation.methodLabel}';
    final subline = confirmation.followedSuggestion
        ? (confirmation.savedPaise > 0
              ? "Estimates from bank rules and your past payments, compared with your default card. Your bank's statement is final."
              : null)
        : 'Next time: try the suggested card';

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        content: InkWell(
          onTap: () {
            messenger.hideCurrentSnackBar();
            GoRouter.maybeOf(context)?.push(Routes.transactions);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                headline,
                style: type.bodyStrong.copyWith(color: colors.background),
              ),
              if (subline != null) ...[
                const SizedBox(height: Space.xxs),
                Text(
                  subline,
                  style: type.caption.copyWith(
                    color: colors.background.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ],
          ),
        ),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => GoRouter.maybeOf(context)?.push(Routes.transactions),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<PaymentConfirmation>>(confirmationsProvider, (
      prev,
      next,
    ) {
      final confirmation = next.value;
      if (confirmation == null) return;
      if (prev?.value?.transactionId == confirmation.transactionId) return;
      _showConfirmationToast(context, confirmation);
    });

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
