import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../components/components.dart';
import '../../format.dart';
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
    final recentTxns =
        ref.watch(recentTransactionsProvider).value ?? const <Transaction>[];
    final pendingPayments =
        ref.watch(pendingPaymentsProvider).value ?? const <PendingPayment>[];
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final updateInfo = ref.watch(updateInfoProvider).value;
    final now = ref.watch(clockProvider)();

    Future<void> openPendingSheet(PendingPayment pending) async {
      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        builder: (sheetCtx) => _DidYouPaySheet(
          pending: pending,
          cards: cards,
          onResolve: ({required bool paid, String? methodId}) =>
              repo.resolvePendingPayment(
                pending.id,
                paid: paid,
                methodId: methodId,
              ),
        ),
      );
    }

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
          recentTransactions: recentTxns,
          pendingPayments: pendingPayments,
          updateInfo: updateInfo,
          now: now,
          isDemo: repo.isDemo,
          onResolvePending: openPendingSheet,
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
    required this.recentTransactions,
    required this.pendingPayments,
    required this.updateInfo,
    required this.now,
    required this.isDemo,
    required this.onResolvePending,
    required this.onGo,
    required this.onPush,
  });

  final DashboardSummary summary;
  final List<Transaction> recentTransactions;
  final List<PendingPayment> pendingPayments;
  final UpdateInfo? updateInfo;
  final DateTime now;
  final bool isDemo;
  final ValueChanged<PendingPayment> onResolvePending;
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
                        'Demo · sample data, nothing is saved',
                        style: type.caption.copyWith(color: colors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (updateInfo != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.item,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update available · v${updateInfo!.version}',
                            style: type.bodyStrong,
                          ),
                          if (updateInfo!.notes != null)
                            Text(updateInfo!.notes!, style: type.caption),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: updateInfo!.url.toString()),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied update link to clipboard.'),
                          ),
                        );
                      },
                      child: const Text('Copy link'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (pendingPayments.isNotEmpty) ...[
          for (final pending in pendingPayments.take(1))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                Space.item,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(
                    color: colors.warning,
                    width: Space.hairline,
                  ),
                ),
                child: ListTile(
                  title: Text(
                    'Did you pay ${formatRupees(pending.purchase.amountPaise)} at ${pending.purchase.merchant.name}?',
                    style: type.bodyStrong,
                  ),
                  subtitle: const Text('Tap to confirm card or dismiss'),
                  trailing: const Icon(ClutchIcons.chevronRight),
                  onTap: () => onResolvePending(pending),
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
        if (recentTransactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.screen,
              vertical: Space.tight,
            ),
            child: Text(
              'Confirmed payments and bank SMS spends will appear here.',
              style: type.caption,
            ),
          )
        else ...[
          const Divider(),
          for (final tx in recentTransactions.take(5)) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.screen,
                vertical: Space.item,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tx.merchant, style: type.bodyStrong),
                        const SizedBox(height: Space.xxs),
                        Text(
                          '${_categoryLabel(tx.category)} · ${shortDate(tx.at)}',
                          style: type.caption,
                        ),
                      ],
                    ),
                  ),
                  Money(
                    tx.direction == TxnDirection.spend
                        ? tx.amountPaise
                        : -tx.amountPaise,
                    role: MoneyRole.bodyStrong,
                    tone: tx.direction == TxnDirection.spend
                        ? MoneyTone.neutral
                        : MoneyTone.positive,
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
        ],
      ],
    );
  }
}

class _DidYouPaySheet extends StatefulWidget {
  const _DidYouPaySheet({
    required this.pending,
    required this.cards,
    required this.onResolve,
  });

  final PendingPayment pending;
  final List<UserCard> cards;
  final Future<void> Function({required bool paid, String? methodId}) onResolve;

  @override
  State<_DidYouPaySheet> createState() => _DidYouPaySheetState();
}

class _DidYouPaySheetState extends State<_DidYouPaySheet> {
  bool _pickingDifferent = false;
  bool _busy = false;

  Future<void> _submit({required bool paid, String? methodId}) async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onResolve(paid: paid, methodId: methodId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final p = widget.pending;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Did you pay?', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              '${p.purchase.merchant.name} · ${formatRupees(p.purchase.amountPaise)}',
              style: type.bodyStrong,
            ),
            const SizedBox(height: Space.md),
            if (!_pickingDifferent) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () =>
                            _submit(paid: true, methodId: p.suggestedMethodId),
                  child: const Text('Yes, with suggested card'),
                ),
              ),
              const SizedBox(height: Space.tight),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _pickingDifferent = true),
                  child: const Text('Yes, used a different card'),
                ),
              ),
              const SizedBox(height: Space.tight),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _busy ? null : () => _submit(paid: false),
                  child: const Text("No, I didn't pay"),
                ),
              ),
            ] else ...[
              Text('Which card did you use?', style: type.section),
              const SizedBox(height: Space.tight),
              for (final card in widget.cards)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(card.label),
                  subtitle: Text('Ends in ${card.last4}'),
                  onTap: _busy
                      ? null
                      : () => _submit(paid: true, methodId: card.id),
                ),
            ],
          ],
        ),
      ),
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
