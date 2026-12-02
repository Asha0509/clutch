import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Home screen: quiet daily overview of savings, today's best card by category,
/// next milestone progress, and alerts needing attention.
///
/// Focal point: the single raised white "Saved this month" summary surface.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// Optional override for navigation in widget tests without a GoRouter.
  final ValueChanged<String>? onNavigate;

  void _go(BuildContext context, String location) {
    if (onNavigate != null) {
      onNavigate!(location);
      return;
    }
    context.go(location);
  }

  void _push(BuildContext context, String location) {
    if (onNavigate != null) {
      onNavigate!(location);
      return;
    }
    context.push(location);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final repo = ref.watch(clutchRepositoryProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final now = ref.watch(clockProvider)();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clutch'),
        actions: [
          IconButton(
            onPressed: () => _push(context, Routes.alerts),
            tooltip: 'Alerts',
            icon: const Icon(ClutchIcons.notifications),
          ),
          Padding(
            padding: const EdgeInsets.only(right: Space.md),
            child: IconButton(
              onPressed: () => _push(context, Routes.settings),
              tooltip: 'Profile and settings',
              icon: CircleAvatar(
                radius: Space.md,
                backgroundColor: colors.surfaceMuted,
                foregroundColor: colors.ink,
                child: const Icon(ClutchIcons.person, size: Space.screen),
              ),
            ),
          ),
        ],
      ),
      body: dashboardAsync.when(
        loading: () => const _HomeSkeleton(),
        error: (error, _) =>
            _HomeError(onRetry: () => ref.invalidate(dashboardProvider)),
        data: (summary) => _HomeBody(
          summary: summary,
          now: now,
          isDemo: repo.isDemo,
          onGo: (loc) => _go(context, loc),
          onPush: (loc) => _push(context, loc),
        ),
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 0,
        onSelect: onNavigate == null
            ? null
            : (index) => onNavigate!(ClutchNavBar.routes[index]),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.summary,
    required this.now,
    required this.isDemo,
    required this.onGo,
    required this.onPush,
  });

  final DashboardSummary summary;
  final DateTime now;
  final bool isDemo;
  final ValueChanged<String> onGo;
  final ValueChanged<String> onPush;

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return ListView(
      padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
      children: [
        if (isDemo) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.item,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(
                  color: colors.hairline,
                  width: Space.hairline,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.item,
                  vertical: Space.tight,
                ),
                child: Row(
                  children: [
                    Icon(
                      ClutchIcons.info,
                      size: Space.md,
                      color: colors.inkSecondary,
                    ),
                    const SizedBox(width: Space.tight),
                    Expanded(
                      child: Text(
                        'Demo mode · sample cards and numbers, nothing is saved.',
                        style: type.caption.copyWith(color: colors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(Radii.surface),
              border: Border.all(color: colors.hairline, width: Space.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => onGo(Routes.insights),
                    borderRadius: BorderRadius.circular(Radii.control),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.xs),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Saved this month', style: type.caption),
                          const SizedBox(height: Space.xxs),
                          Money(
                            summary.savedThisMonthPaise,
                            role: MoneyRole.hero,
                            tone: summary.savedThisMonthPaise > 0
                                ? MoneyTone.positive
                                : MoneyTone.neutral,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Today', style: type.caption),
                            const SizedBox(height: Space.xxs),
                            Money(
                              summary.savedTodayPaise,
                              role: MoneyRole.bodyStrong,
                              tone: MoneyTone.neutral,
                              textAlign: TextAlign.start,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('This year', style: type.caption),
                            const SizedBox(height: Space.xxs),
                            Money(
                              summary.savedThisYearPaise,
                              role: MoneyRole.bodyStrong,
                              tone: MoneyTone.neutral,
                              textAlign: TextAlign.start,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  const Divider(),
                  const SizedBox(height: Space.xxs),
                  InkWell(
                    onTap: () => onPush(Routes.stores),
                    borderRadius: BorderRadius.circular(Radii.control),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: Space.touch),
                      child: Row(
                        children: [
                          Icon(
                            ClutchIcons.search,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                          const SizedBox(width: Space.tight),
                          Expanded(
                            child: Text(
                              'Shopping online? Check a store',
                              style: type.section,
                            ),
                          ),
                          Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.section),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: Row(
            children: [
              Expanded(child: Text("Today's best card", style: type.section)),
              TextButton(
                onPressed: () => onGo(Routes.wallet),
                child: const Text('Cards'),
              ),
            ],
          ),
        ),
        if (summary.todaysBest.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.screen,
              vertical: Space.item,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add your cards to see which one wins in each category.',
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
                const SizedBox(height: Space.item),
                OutlinedButton(
                  onPressed: () => onGo(Routes.wallet),
                  child: const Text('Add a card'),
                ),
              ],
            ),
          )
        else ...[
          const Divider(),
          for (final pick in summary.todaysBest) ...[
            InkWell(
              onTap: () => onPush(Routes.stores),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.touch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.screen,
                    vertical: Space.item,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: Space.accentBar,
                        height: Space.lg,
                        decoration: BoxDecoration(
                          color: BankAccents.of(pick.bank),
                          borderRadius: BorderRadius.circular(Radii.full),
                        ),
                      ),
                      const SizedBox(width: Space.item),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _categoryLabel(pick.category),
                              style: type.bodyStrong,
                            ),
                            Text(
                              pick.switchedRecently
                                  ? '${pick.cardLabel} · Updated'
                                  : pick.cardLabel,
                              style: type.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.md),
                      Text(
                        pick.rateLabel,
                        style: type.bodyStrong.copyWith(color: colors.positive),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
          ],
        ],
        if (summary.nextMilestone != null) ...[
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Next milestone', style: type.section),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: ProgressLine.fromMilestone(
              summary.nextMilestone!,
              now: now,
              onTap: () => onPush(Routes.card(summary.nextMilestone!.cardId)),
            ),
          ),
        ],
        if (summary.topAlerts.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Row(
              children: [
                Expanded(child: Text('Needs attention', style: type.section)),
                TextButton(
                  onPressed: () => onPush(Routes.alerts),
                  child: const Text('All alerts'),
                ),
              ],
            ),
          ),
          const Divider(),
          for (final alert in summary.topAlerts) ...[
            AlertRow.fromAlert(alert, onAction: () => onPush(alert.deepLink)),
            const Divider(),
          ],
        ],
        const SizedBox(height: Space.section),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: Row(
            children: [
              Expanded(child: Text('Recent payments', style: type.section)),
              TextButton(
                // TODO(issue #6): Replace '/transactions' with Routes.transactions.
                onPressed: () => onPush('/transactions'),
                child: const Text('All spends'),
              ),
            ],
          ),
        ),
        // TODO(issue #6): Render summary.recentTransactions once added to
        // DashboardSummary in clutch_contract.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.screen,
            vertical: Space.tight,
          ),
          child: Text(
            'Confirmed payments and bank SMS spends will appear here.',
            style: type.caption,
          ),
        ),
      ],
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.xs),
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        Container(
          padding: const EdgeInsets.all(Space.screen),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(Radii.surface),
            border: Border.all(color: colors.hairline, width: Space.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(0.35, Space.item),
              const SizedBox(height: Space.tight),
              bar(0.5, Space.xl),
              const SizedBox(height: Space.lg),
              bar(0.8, Space.md),
            ],
          ),
        ),
        const SizedBox(height: Space.section),
        bar(0.4, Space.md),
        const SizedBox(height: Space.md),
        bar(1.0, Space.touch),
        const SizedBox(height: Space.item),
        bar(1.0, Space.touch),
      ],
    );
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.all(Space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Could not load your summary', style: type.bodyStrong),
          const SizedBox(height: Space.tight),
          Text(
            'Your cards and rules are still saved on this device.',
            style: type.caption,
          ),
          const SizedBox(height: Space.md),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
