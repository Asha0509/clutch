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
import '../insights/missed_savings_screen.dart';
import '../settings/gmail_consent_sheet.dart';

/// Home screen: quiet daily overview of savings, today's best card by category,
/// next milestone progress, alerts needing attention, pending payment prompt,
/// update banner, and recent payments.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// Optional override for navigation in widget tests without a GoRouter.
  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final Set<String> _autoPromptedIds = {};
  bool _pendingSheetOpen = false;

  void _go(BuildContext context, String location) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(location);
      return;
    }
    context.go(location);
  }

  void _push(BuildContext context, String location) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(location);
      return;
    }
    context.push(location);
  }

  bool _canRetryUpiWithoutAmount(PendingPayment p) =>
      p.purchase.channel == PayChannel.upiQr &&
      p.purchase.merchant.upiId != null;

  Future<String?> _retryUpiWithoutAmount(
    PendingPayment pending, {
    bool showSnackBar = true,
  }) async {
    final merchant = pending.purchase.merchant;
    final opened = await ref
        .read(clutchRepositoryProvider)
        .openPayAppWithoutAmount(merchant);
    if (!mounted) return null;
    if (!opened) {
      final upi = merchant.upiId;
      if (upi != null) {
        await Clipboard.setData(ClipboardData(text: upi));
      }
      if (!mounted) return null;
      final notice = upi != null
          ? 'No UPI app opened. Copied $upi — open your UPI app to pay.'
          : 'No UPI app opened on this device.';
      if (showSnackBar) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(notice)));
      }
      return notice;
    }
    return null;
  }

  Future<void> _openAllClosestRewards(
    List<MilestoneStatus> rewards,
    DateTime now,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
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
                  Expanded(
                    child: Text(
                      'Closest to a reward',
                      style: sheetCtx.type.title,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              const SizedBox(height: Space.tight),
              for (var i = 0; i < rewards.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ProgressLine.fromMilestone(
                  rewards[i],
                  now: now,
                  closestStyle: true,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _push(context, Routes.card(rewards[i].cardId));
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPendingSheet(
    PendingPayment pending,
    List<UserCard> cards,
    List<BankAccount> accounts,
  ) async {
    if (_pendingSheetOpen || !mounted) return;
    _pendingSheetOpen = true;
    final repo = ref.read(clutchRepositoryProvider);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetCtx) => _DidYouPaySheet(
          pending: pending,
          cards: cards,
          accounts: accounts,
          onResolve: ({required bool paid, String? methodId}) async {
            await repo.resolvePendingPayment(
              pending.id,
              paid: paid,
              methodId: methodId,
            );
            ref.invalidate(closestRewardsProvider);
          },
          onRate: (problem) => repo.rateSuggestion(
            pending.purchase,
            suggestedMethodId: pending.suggestedMethodId,
            problem: problem,
          ),
          onRetryWithoutAmount: _canRetryUpiWithoutAmount(pending)
              ? () => _retryUpiWithoutAmount(pending, showSnackBar: false)
              : null,
        ),
      );
    } finally {
      _pendingSheetOpen = false;
    }
  }

  Future<void> _openUpdateNotes(UpdateInfo info) async {
    final repo = ref.read(clutchRepositoryProvider);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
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
                  Expanded(
                    child: Text(
                      'Clutch ${info.version}',
                      style: context.type.title,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              if (info.notes != null && info.notes!.isNotEmpty) ...[
                const SizedBox(height: Space.tight),
                Text(info.notes!, style: context.type.body),
              ],
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).maybePop();
                    repo.openUpdate(info);
                  },
                  child: const Text('Update'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final repo = ref.watch(clutchRepositoryProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final recentTxns =
        ref.watch(recentTransactionsProvider).value ?? const <Transaction>[];
    final pendingPayments =
        ref.watch(pendingPaymentsProvider).value ?? const <PendingPayment>[];
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.watch(accountsProvider).value ?? const <BankAccount>[];
    final updateInfo = ref.watch(updateInfoProvider).value;
    final closestRewards =
        ref.watch(closestRewardsProvider).value ?? const <MilestoneStatus>[];
    final paymentQuestions =
        ref.watch(paymentQuestionsProvider).value ?? const <PaymentQuestion>[];
    final smallPaymentsNotice = ref.watch(smallPaymentsNoticeProvider).value;
    final now = ref.watch(clockProvider)();
    final missedReport = ref
        .watch(
          missedSavingsProvider(
            missedSavingsRange(MissedSavingsPeriod.lastMonth, now),
          ),
        )
        .value;

    // Auto-open the Did-you-pay sheet once per pending payment when on Home.
    if (pendingPayments.isNotEmpty && !_pendingSheetOpen) {
      final first = pendingPayments.first;
      if (_autoPromptedIds.add(first.id)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _openPendingSheet(first, cards, accounts);
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const ClutchBrandWordmark(height: 28),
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
        data: (summary) => RefreshIndicator(
          onRefresh: () async {
            HapticFeedback.lightImpact();
            ref.invalidate(dashboardProvider);
            ref.invalidate(recentTransactionsProvider);
            ref.invalidate(pendingPaymentsProvider);
            ref.invalidate(closestRewardsProvider);
            ref.invalidate(
              missedSavingsProvider(
                missedSavingsRange(MissedSavingsPeriod.lastMonth, now),
              ),
            );
          },
          child: _HomeBody(
            summary: summary,
            closestRewards: closestRewards,
            paymentQuestionsCount: paymentQuestions.length,
            smallPaymentsNotice: smallPaymentsNotice,
            recentTransactions: recentTxns,
            pendingPayments: pendingPayments,
            updateInfo: updateInfo,
            missedReport: missedReport,
            now: now,
            isDemo: repo.isDemo,
            onShareSavings: () => showSavingsShareSheet(
              context,
              savedThisMonthPaise: summary.savedThisMonthPaise,
              savedThisYearPaise: summary.savedThisYearPaise,
            ),
            onSeeAllClosestRewards: () =>
                _openAllClosestRewards(closestRewards, now),
            onOpenUpdate: () {
              if (updateInfo != null) repo.openUpdate(updateInfo);
            },
            onTapUpdateNotes: () {
              if (updateInfo != null) _openUpdateNotes(updateInfo);
            },
            onOpenPaymentQuestions: () => showPaymentQuestionsSheet(context),
            onConnectGmail: () async {
              await showGmailConsentSheet(context, ref);
              ref.invalidate(smallPaymentsNoticeProvider);
            },
            onDismissSmallPaymentsNotice: () async {
              await repo.dismissSmallPaymentsNotice();
              ref.invalidate(smallPaymentsNoticeProvider);
            },
            onOpenMissedSavings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MissedSavingsScreen(),
              ),
            ),
            onResolvePending: (p) => _openPendingSheet(p, cards, accounts),
            onRetryPendingUpi: _retryUpiWithoutAmount,
            onGo: (loc) => _go(context, loc),
            onPush: (loc) => _push(context, loc),
          ),
        ),
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 0,
        onSelect: widget.onNavigate == null
            ? null
            : (index) => widget.onNavigate!(ClutchNavBar.routes[index]),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.summary,
    required this.closestRewards,
    required this.paymentQuestionsCount,
    required this.smallPaymentsNotice,
    required this.recentTransactions,
    required this.pendingPayments,
    required this.updateInfo,
    required this.missedReport,
    required this.now,
    required this.isDemo,
    required this.onShareSavings,
    required this.onSeeAllClosestRewards,
    required this.onOpenUpdate,
    required this.onTapUpdateNotes,
    required this.onOpenPaymentQuestions,
    required this.onConnectGmail,
    required this.onDismissSmallPaymentsNotice,
    required this.onOpenMissedSavings,
    required this.onResolvePending,
    required this.onRetryPendingUpi,
    required this.onGo,
    required this.onPush,
  });

  final DashboardSummary summary;
  final List<MilestoneStatus> closestRewards;
  final int paymentQuestionsCount;
  final String? smallPaymentsNotice;
  final List<Transaction> recentTransactions;
  final List<PendingPayment> pendingPayments;
  final UpdateInfo? updateInfo;
  final MissedSavingsReport? missedReport;
  final DateTime now;
  final bool isDemo;
  final VoidCallback onShareSavings;
  final VoidCallback onSeeAllClosestRewards;
  final VoidCallback onOpenUpdate;
  final VoidCallback onTapUpdateNotes;
  final VoidCallback onOpenPaymentQuestions;
  final VoidCallback onConnectGmail;
  final VoidCallback onDismissSmallPaymentsNotice;
  final VoidCallback onOpenMissedSavings;
  final ValueChanged<PendingPayment> onResolvePending;
  final Future<void> Function(PendingPayment) onRetryPendingUpi;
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
            child: Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.control),
                side: BorderSide(color: colors.hairline, width: Space.hairline),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTapUpdateNotes,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.item,
                    vertical: Space.tight,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Clutch ${updateInfo!.version} is available',
                          style: type.bodyStrong,
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenUpdate,
                        child: const Text('Update'),
                      ),
                    ],
                  ),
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
              child: Material(
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.control),
                  side: BorderSide(
                    color: colors.warning,
                    width: Space.hairline,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      title: Text(
                        'Did you pay ${pending.purchase.merchant.name} ${formatRupees(pending.purchase.amountPaise)}?',
                        style: type.bodyStrong,
                      ),
                      subtitle: const Text('Tap to confirm card or dismiss'),
                      trailing: const Icon(ClutchIcons.chevronRight),
                      onTap: () => onResolvePending(pending),
                    ),
                    if (pending.purchase.channel == PayChannel.upiQr &&
                        pending.purchase.merchant.upiId != null) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.md,
                          Space.xs,
                          Space.md,
                          Space.xs,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Type ${formatRupees(pending.purchase.amountPaise)} in your UPI app.',
                              style: type.caption,
                            ),
                            TextButton(
                              onPressed: () => onRetryPendingUpi(pending),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.inkSecondary,
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'UPI app refused it? Try again',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: Material(
            color: ClutchColors.light.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.surface),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => onGo(Routes.insights),
                          borderRadius: BorderRadius.circular(Radii.control),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.xs,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Saved this month',
                                        style: type.caption.copyWith(
                                          color: ClutchColors.light.onPrimary
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Space.xs),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(
                                        Radii.full,
                                      ),
                                      onTap: () {
                                        showDialog<void>(
                                          context: context,
                                          builder: (dialogContext) =>
                                              AlertDialog(
                                                title: const Text(
                                                  'How savings are estimated',
                                                ),
                                                content: const Text(
                                                  "Estimates from bank rules and your past payments, compared with your default card. Your bank's statement is final.",
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.of(
                                                          dialogContext,
                                                        ).pop(),
                                                    child: const Text('Got it'),
                                                  ),
                                                ],
                                              ),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(2),
                                        child: Icon(
                                          ClutchIcons.info,
                                          size: 15,
                                          semanticLabel:
                                              'How savings are estimated',
                                          color: ClutchColors.light.onPrimary
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: Space.xxs),
                                TweenAnimationBuilder<int>(
                                  tween: IntTween(
                                    begin: 0,
                                    end: summary.savedThisMonthPaise,
                                  ),
                                  duration: Motion.countUp,
                                  curve: Motion.standard,
                                  builder: (context, value, _) => Text(
                                    formatRupees(value),
                                    style: type.hero.copyWith(
                                      color: summary.savedThisMonthPaise > 0
                                          ? ClutchColors.dark.positive
                                          : ClutchColors.light.onPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (summary.savedThisMonthPaise > 0)
                        TextButton(
                          onPressed: onShareSavings,
                          style: TextButton.styleFrom(
                            foregroundColor: ClutchColors.light.onPrimary
                                .withValues(alpha: 0.85),
                          ),
                          child: const Text('Share'),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Today',
                              style: type.caption.copyWith(
                                color: ClutchColors.light.onPrimary.withValues(
                                  alpha: 0.68,
                                ),
                              ),
                            ),
                            const SizedBox(height: Space.xxs),
                            Text(
                              formatRupees(summary.savedTodayPaise),
                              style: type.bodyStrong.copyWith(
                                color: ClutchColors.light.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'This year',
                              style: type.caption.copyWith(
                                color: ClutchColors.light.onPrimary.withValues(
                                  alpha: 0.68,
                                ),
                              ),
                            ),
                            const SizedBox(height: Space.xxs),
                            Text(
                              formatRupees(summary.savedThisYearPaise),
                              style: type.bodyStrong.copyWith(
                                color: ClutchColors.light.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  Divider(
                    color: ClutchColors.light.onPrimary.withValues(alpha: 0.14),
                  ),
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
                            color: ClutchColors.light.brandOrange,
                          ),
                          const SizedBox(width: Space.tight),
                          Expanded(
                            child: Text(
                              'Shopping online? Check a store',
                              style: type.section.copyWith(
                                color: ClutchColors.light.onPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: ClutchColors.light.onPrimary.withValues(
                              alpha: 0.72,
                            ),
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
        if (paymentQuestionsCount > 0) ...[
          const SizedBox(height: Space.item),
          CheckPaymentsCard(
            count: paymentQuestionsCount,
            onTap: onOpenPaymentQuestions,
          ),
        ],
        if (missedReport != null &&
            missedReport!.missedPaise >= rupees(100)) ...[
          const SizedBox(height: Space.item),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.control),
                side: BorderSide(color: colors.hairline, width: Space.hairline),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                title: Text(
                  'Last month you left ${formatRupees(missedReport!.missedPaise)} on the table',
                  style: type.bodyStrong,
                ),
                subtitle: Text(
                  '${missedReport!.transactionsChecked} payments checked · Tap to see where',
                  style: type.caption,
                ),
                trailing: Icon(
                  ClutchIcons.chevronRight,
                  size: Space.screen,
                  color: colors.inkSecondary,
                ),
                onTap: onOpenMissedSavings,
              ),
            ),
          ),
        ],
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
        else
          InsetGroup(
            children: [
              for (final pick in summary.todaysBest)
                InkWell(
                  onTap: () => onPush(Routes.stores),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.touch),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.md,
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
                            style: type.bodyStrong.copyWith(
                              color: colors.positive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (closestRewards.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              closestRewards.length > 3 ? 0 : Space.tight,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Closest to a reward', style: type.section),
                ),
                if (closestRewards.length > 3)
                  TextButton(
                    onPressed: onSeeAllClosestRewards,
                    child: const Text('See all'),
                  ),
              ],
            ),
          ),
          InsetGroup(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            children: [
              for (final milestone in closestRewards.take(3))
                ProgressLine.fromMilestone(
                  milestone,
                  now: now,
                  closestStyle: true,
                  onTap: () => onPush(Routes.card(milestone.cardId)),
                ),
            ],
          ),
        ] else if (summary.nextMilestone != null) ...[
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.tight,
            ),
            child: Text('Next milestone', style: type.section),
          ),
          InsetGroup(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            children: [
              ProgressLine.fromMilestone(
                summary.nextMilestone!,
                now: now,
                onTap: () => onPush(Routes.card(summary.nextMilestone!.cardId)),
              ),
            ],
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
          InsetGroup(
            children: [
              for (final alert in summary.topAlerts)
                AlertRow.fromAlert(
                  alert,
                  onAction: () => onPush(alert.deepLink),
                ),
            ],
          ),
        ],
        if (smallPaymentsNotice != null && smallPaymentsNotice!.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          SmallPaymentsNoticeCard(
            notice: smallPaymentsNotice!,
            onConnectGmail: onConnectGmail,
            onDismiss: onDismissSmallPaymentsNotice,
          ),
        ],
        const SizedBox(height: Space.section),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: Row(
            children: [
              Expanded(child: Text('Recent payments', style: type.section)),
              TextButton(
                onPressed: () => onPush(Routes.transactions),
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
        else
          InsetGroup(
            children: [
              for (final tx in recentTransactions.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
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
            ],
          ),
      ],
    );
  }
}

class _DidYouPaySheet extends StatefulWidget {
  const _DidYouPaySheet({
    required this.pending,
    required this.cards,
    required this.accounts,
    required this.onResolve,
    required this.onRate,
    this.onRetryWithoutAmount,
  });

  final PendingPayment pending;
  final List<UserCard> cards;
  final List<BankAccount> accounts;
  final Future<void> Function({required bool paid, String? methodId}) onResolve;
  final Future<void> Function(SuggestionProblem? problem) onRate;
  final Future<String?> Function()? onRetryWithoutAmount;

  @override
  State<_DidYouPaySheet> createState() => _DidYouPaySheetState();
}

class _DidYouPaySheetState extends State<_DidYouPaySheet> {
  bool _pickingDifferent = false;
  bool _busy = false;
  bool _confirmed = false;
  String? _retryNotice;

  Future<void> _submit({required bool paid, String? methodId}) async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onResolve(paid: paid, methodId: methodId);
    if (!mounted) return;
    if (paid && !widget.pending.purchase.merchant.isPerson) {
      setState(() {
        _busy = false;
        _confirmed = true;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _retry() async {
    final cb = widget.onRetryWithoutAmount;
    if (_busy || cb == null) return;
    final notice = await cb();
    if (!mounted) return;
    setState(() => _retryNotice = notice);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final p = widget.pending;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg,
        ),
        child: _confirmed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        ClutchIcons.checkCircle,
                        size: Space.lg,
                        color: colors.positive,
                      ),
                      const SizedBox(width: Space.tight),
                      Expanded(
                        child: Text('Payment recorded', style: type.title),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.tight),
                  Text(
                    '${formatRupees(p.purchase.amountPaise)} at ${p.purchase.merchant.name}',
                    style: type.body.copyWith(color: colors.inkSecondary),
                  ),
                  const SizedBox(height: Space.md),
                  SuggestionRatingCard(onRate: widget.onRate),
                  const SizedBox(height: Space.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Did you pay ${p.purchase.merchant.name} ${formatRupees(p.purchase.amountPaise)}?',
                          style: type.title,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: 'Close',
                        icon: const Icon(ClutchIcons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  if (!_pickingDifferent) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : () => _submit(paid: true),
                        child: const Text('Yes'),
                      ),
                    ),
                    const SizedBox(height: Space.tight),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _pickingDifferent = true),
                        child: const Text('Yes, with another card'),
                      ),
                    ),
                    const SizedBox(height: Space.tight),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _busy ? null : () => _submit(paid: false),
                        child: const Text('No'),
                      ),
                    ),
                    if (widget.onRetryWithoutAmount != null) ...[
                      const SizedBox(height: Space.tight),
                      const Divider(),
                      const SizedBox(height: Space.tight),
                      Center(
                        child: Text(
                          'Type ${formatRupees(p.purchase.amountPaise)} in your UPI app.',
                          style: type.caption,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _busy ? null : _retry,
                          style: TextButton.styleFrom(
                            foregroundColor: colors.inkSecondary,
                          ),
                          child: const Text('UPI app refused it? Try again'),
                        ),
                      ),
                      if (_retryNotice != null) ...[
                        const SizedBox(height: Space.xs),
                        Center(
                          child: Text(
                            _retryNotice!,
                            style: type.caption.copyWith(color: colors.warning),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ] else ...[
                    Text(
                      'Which card or account did you use?',
                      style: type.section,
                    ),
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
                    for (final acct in widget.accounts) ...[
                      if (acct.upiEnabled)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${acct.label} (UPI)'),
                          onTap: _busy
                              ? null
                              : () => _submit(
                                  paid: true,
                                  methodId: '${acct.id}:upi',
                                ),
                        ),
                      if (acct.hasDebitCard)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            acct.debitLast4 != null
                                ? '${acct.label} Debit · ${acct.debitLast4}'
                                : '${acct.label} Debit card',
                          ),
                          onTap: _busy
                              ? null
                              : () => _submit(
                                  paid: true,
                                  methodId: '${acct.id}:debit',
                                ),
                        ),
                    ],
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
