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
import '../spends/transactions_screen.dart';
import 'bank_updates_screen.dart';
import 'clutch_report_screen.dart';
import 'missed_savings_screen.dart';
import 'new_cards_screen.dart';

/// SPEC §5 Insights screen powered by [ClutchRepository.watchInsightsFeed]:
/// policy changes, bank tie-ups & offers ranked by your 90-day spend,
/// clearly labelled [CardAdvice], and card check-up (₹ at risk).
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  Period _period = Period.month;
  final Set<String> _usefulTipIds = <String>{};

  String _periodLabel(Period p) => switch (p) {
    Period.month => 'Month',
    Period.quarter => 'Quarter',
    Period.year => 'Year',
  };

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(insightsProvider(_period));
    final feed = ref.watch(insightsFeedProvider).value ?? const InsightsFeed();
    final isLite = ref.watch(isLiteBuildProvider).value ?? false;
    final accuracyAsync = ref.watch(pointsAccuracyProvider);
    final coachAsync = ref.watch(coachTipsProvider);
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final cardNames = {for (final c in cards) c.id: c.label};
    final now = ref.watch(clockProvider)();
    final missedReport = ref
        .watch(
          missedSavingsProvider(
            missedSavingsRange(MissedSavingsPeriod.lastMonth, now),
          ),
        )
        .value;
    final colors = context.colors;
    final type = context.type;

    void push(String location, {Object? extra}) {
      if (widget.onNavigate != null) {
        widget.onNavigate!(location);
        return;
      }
      context.push(location, extra: extra);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.tight),
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      BankUpdatesScreen(onNavigate: widget.onNavigate),
                ),
              ),
              child: const Text('Bank updates'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.md,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(
                  color: colors.hairline,
                  width: Space.hairline,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    for (var i = 0; i < Period.values.length; i++) ...[
                      if (i > 0)
                        VerticalDivider(
                          width: Space.hairline,
                          thickness: Space.hairline,
                          color: colors.hairline,
                        ),
                      Expanded(
                        child: Material(
                          color: Period.values[i] == _period
                              ? colors.surfaceMuted
                              : Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _period = Period.values[i]),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: Space.touch,
                              ),
                              child: Center(
                                child: Text(
                                  _periodLabel(Period.values[i]),
                                  style: type.caption.copyWith(
                                    color: Period.values[i] == _period
                                        ? colors.ink
                                        : colors.inkSecondary,
                                    fontWeight: Period.values[i] == _period
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: summaryAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(Space.screen),
                child: Text('Could not load insights.', style: type.body),
              ),
              data: (summary) {
                final ratePct = (summary.effectiveRewardRate * 100)
                    .toStringAsFixed(1);
                final atRisk = feed.atRiskPaise > 0
                    ? feed.atRiskPaise
                    : summary.atRiskPaise;

                return RefreshIndicator(
                  onRefresh: () async {
                    HapticFeedback.lightImpact();
                    ref.invalidate(insightsProvider(_period));
                    ref.invalidate(insightsFeedProvider);
                    ref.invalidate(pointsAccuracyProvider);
                    ref.invalidate(coachTipsProvider);
                    ref.invalidate(
                      missedSavingsProvider(
                        missedSavingsRange(MissedSavingsPeriod.lastMonth, now),
                      ),
                    );
                  },
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: Space.xl),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.screen,
                          0,
                          Space.screen,
                          Space.md,
                        ),
                        child: Material(
                          color: colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.surface),
                            side: BorderSide(
                              color: colors.hairline,
                              width: Space.hairline,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(Space.md),
                            title: Text(
                              missedReport != null
                                  ? 'Last month you left ${formatRupees(missedReport.missedPaise)} on the table'
                                  : 'Money left on the table',
                              style: type.bodyStrong,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: Space.xxs),
                              child: Text(
                                missedReport != null
                                    ? 'You earned ${formatRupees(missedReport.earnedPaise)} · best possible ${formatRupees(missedReport.bestPaise)} · ${missedReport.transactionsChecked} payments checked'
                                    : 'See which past payments could have earned more',
                                style: type.caption,
                              ),
                            ),
                            trailing: Icon(
                              ClutchIcons.chevronRight,
                              size: Space.screen,
                              color: colors.inkSecondary,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const MissedSavingsScreen(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (summary.spendPaise == 0 &&
                          feed.changes.isEmpty &&
                          feed.advice.isEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen,
                            0,
                            Space.screen,
                            Space.md,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(
                                Radii.surface,
                              ),
                              border: Border.all(
                                color: colors.hairline,
                                width: Space.hairline,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(Space.screen),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isLite
                                        ? 'Import a statement or log spends to see insights'
                                        : 'Allow SMS to see card insights',
                                    style: type.bodyStrong,
                                  ),
                                  const SizedBox(height: Space.xs),
                                  Text(
                                    isLite
                                        ? 'Import a bank statement PDF or add a spend by hand so Clutch can spot missed savings, caps and card suggestions.'
                                        : 'Import bank SMS or add a spend by hand so Clutch can spot missed savings, caps and card suggestions.',
                                    style: type.caption,
                                  ),
                                  const SizedBox(height: Space.md),
                                  Wrap(
                                    spacing: Space.tight,
                                    runSpacing: Space.tight,
                                    children: [
                                      FilledButton(
                                        onPressed: () => push(Routes.settings),
                                        child: Text(
                                          isLite
                                              ? 'Import statement PDF'
                                              : 'Allow bank SMS',
                                        ),
                                      ),
                                      OutlinedButton(
                                        onPressed: () =>
                                            push(Routes.transactions),
                                        child: const Text(
                                          'Add a spend by hand',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: ClutchColors.light.primary,
                            borderRadius: BorderRadius.circular(Radii.surface),
                            border: Border.all(
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.14,
                              ),
                              width: Space.hairline,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(Space.screen),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Saved over default card',
                                        style: type.caption.copyWith(
                                          color: ClutchColors.light.onPrimary
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ),
                                    if (summary.savedPaise > 0)
                                      TextButton.icon(
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          showSavingsShareSheet(
                                            context,
                                            savedThisMonthPaise:
                                                summary.savedPaise,
                                            periodLabel: _periodLabel(_period)
                                                .toLowerCase(),
                                          );
                                        },
                                        icon: const Icon(
                                          ClutchIcons.openInNew,
                                          size: Space.md,
                                        ),
                                        label: const Text('Share'),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              ClutchColors.dark.focus,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Space.xs,
                                            vertical: Space.xxs,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: Space.xxs),
                                Text(
                                  formatRupees(summary.savedPaise),
                                  style: type.hero.copyWith(
                                    color: summary.savedPaise > 0
                                        ? ClutchColors.dark.positive
                                        : ClutchColors.light.onPrimary,
                                  ),
                                ),
                                const SizedBox(height: Space.md),
                                Divider(
                                  color: ClutchColors.light.onPrimary
                                      .withValues(alpha: 0.14),
                                  height: Space.hairline,
                                ),
                                const SizedBox(height: Space.item),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatCell(
                                        label: 'Rewards ($ratePct%)',
                                        labelColor: ClutchColors.light.onPrimary
                                            .withValues(alpha: 0.72),
                                        child: Text(
                                          formatRupees(summary.rewardsPaise),
                                          style: type.bodyStrong.copyWith(
                                            color: ClutchColors.dark.positive,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: _StatCell(
                                        label: 'Card check-up (at risk)',
                                        labelColor: ClutchColors.light.onPrimary
                                            .withValues(alpha: 0.72),
                                        child: Text(
                                          formatRupees(atRisk),
                                          style: type.bodyStrong.copyWith(
                                            color: atRisk > 0
                                                ? ClutchColors.dark.negative
                                                : ClutchColors.light.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (feed.changes.isNotEmpty) ...[
                        const SizedBox(height: Space.section),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen,
                            0,
                            Space.screen,
                            Space.tight,
                          ),
                          child: Text('Policy changes', style: type.section),
                        ),
                        InsetGroup(
                          children: [
                            for (final change in feed.changes)
                              ListTile(
                                title: Text(
                                  change.headline,
                                  style: type.bodyStrong,
                                ),
                                subtitle: Text(
                                  change.impactPaisePerYear >= 0
                                      ? '${change.cardLabel} · Effective ${shortDate(change.effectiveOn)} · Costs ${formatRupees(change.impactPaisePerYear)}/yr'
                                      : '${change.cardLabel} · Effective ${shortDate(change.effectiveOn)} · Saves ${formatRupees(change.impactPaisePerYear.abs())}/yr',
                                  style: type.caption,
                                ),
                                trailing: Icon(
                                  ClutchIcons.chevronRight,
                                  size: Space.screen,
                                  color: colors.inkSecondary,
                                ),
                                onTap: () => push(Routes.bankChange(change.id)),
                              ),
                          ],
                        ),
                      ],
                      if (coachAsync.value case final coachState?)
                        _SavingsCoachSection(
                          state: coachState,
                          usefulTipIds: _usefulTipIds,
                          onOpenTransactions: (category) =>
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TransactionsScreen(
                                    initialCategory: category,
                                  ),
                                ),
                              ),
                          onAnswerTip: (tip, useful) async {
                            final repo = ref.read(clutchRepositoryProvider);
                            await repo.answerCoachTip(tip.id, useful: useful);
                            if (!mounted) return;
                            if (useful) {
                              setState(() => _usefulTipIds.add(tip.id));
                            } else {
                              ref.invalidate(coachTipsProvider);
                            }
                          },
                        ),
                      if (accuracyAsync.hasValue) ...[
                        const SizedBox(height: Space.section),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen,
                            0,
                            Space.screen,
                            Space.tight,
                          ),
                          child: Text(
                            'How accurate is Clutch?',
                            style: type.section,
                          ),
                        ),
                        if (accuracyAsync.value!.isEmpty)
                          InsetGroup(
                            children: [
                              ListTile(
                                title: Text(
                                  'Import two statements in a row for a points card to see how accurate Clutch is',
                                  style: type.body,
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(
                                    top: Space.xxs,
                                  ),
                                  child: Text(
                                    'Import statement PDF',
                                    style: type.caption.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                                trailing: Icon(
                                  ClutchIcons.chevronRight,
                                  size: Space.screen,
                                  color: colors.inkSecondary,
                                ),
                                onTap: () => push(Routes.settings),
                              ),
                            ],
                          )
                        else
                          InsetGroup(
                            children: [
                              for (final acc in accuracyAsync.value!)
                                ListTile(
                                  title: Text(
                                    cardNames[acc.cardId] ?? acc.cardId,
                                    style: type.bodyStrong,
                                  ),
                                  subtitle: Text(
                                    '${acc.cycles.length} ${acc.cycles.length == 1 ? 'cycle' : 'cycles'} compared',
                                    style: type.caption,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (acc.errorBp != null)
                                        Text(
                                          acc.errorBp == 0
                                              ? 'Matched exactly'
                                              : '${(acc.errorBp! / 100).toStringAsFixed(1)}% off',
                                          style: type.bodyStrong,
                                        ),
                                      const SizedBox(width: Space.xs),
                                      Icon(
                                        ClutchIcons.chevronRight,
                                        size: Space.screen,
                                        color: colors.inkSecondary,
                                      ),
                                    ],
                                  ),
                                  onTap: () => push(Routes.card(acc.cardId)),
                                ),
                            ],
                          ),
                      ],
                      const SizedBox(height: Space.section),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Bank tie-ups & discounts',
                                style: type.section,
                              ),
                            ),
                            TextButton(
                              onPressed: () => push(Routes.offers),
                              child: const Text('All offers'),
                            ),
                          ],
                        ),
                      ),
                      if (feed.offers.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                          ),
                          child: Text(
                            'Active merchant discounts for your cards will appear here.',
                            style: type.caption,
                          ),
                        )
                      else
                        InsetGroup(
                          children: [
                            for (final offer in feed.offers)
                              ListTile(
                                title: Text(
                                  offer.merchant,
                                  style: type.bodyStrong,
                                ),
                                subtitle: Text(
                                  [
                                    offer.headline,
                                    if (offer.yourSpendPaise > 0)
                                      'You spent ${formatRupees(offer.yourSpendPaise)} here',
                                    'Until ${shortDate(offer.validTo)}',
                                  ].join(' · '),
                                  style: type.caption,
                                ),
                                trailing: Icon(
                                  ClutchIcons.chevronRight,
                                  size: Space.screen,
                                  color: colors.inkSecondary,
                                ),
                                onTap: () =>
                                    push(Routes.offer(offer.id), extra: offer),
                              ),
                          ],
                        ),
                      if (feed.advice.isNotEmpty) ...[
                        const SizedBox(height: Space.section),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen,
                            0,
                            Space.screen,
                            Space.tight,
                          ),
                          child: Text('Recommendations', style: type.section),
                        ),
                        InsetGroup(
                          children: [
                            for (final item in feed.advice)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Space.md,
                                  vertical: Space.item,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Space.tight,
                                            vertical: Space.xxs,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.surfaceMuted,
                                            borderRadius: BorderRadius.circular(
                                              Radii.xs,
                                            ),
                                          ),
                                          child: Text(
                                            'Suggestions',
                                            style: type.micro,
                                          ),
                                        ),
                                        const Spacer(),
                                        if (item.savesPaisePerYear != null)
                                          Text(
                                            '+${formatRupees(item.savesPaisePerYear!)}/yr',
                                            style: type.bodyStrong.copyWith(
                                              color: colors.positive,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: Space.xs),
                                    Text(item.title, style: type.bodyStrong),
                                    const SizedBox(height: Space.xxs),
                                    Text(item.detail, style: type.caption),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: Space.section),
                      InsetGroup(
                        children: [
                          ListTile(
                            title: Text(
                              'Your Clutch report',
                              style: type.bodyStrong,
                            ),
                            subtitle: Text(
                              'One-page summary of gains, missed rewards, card verdicts and next steps',
                              style: type.caption,
                            ),
                            trailing: Icon(
                              ClutchIcons.chevronRight,
                              size: Space.screen,
                              color: colors.inkSecondary,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ClutchReportScreen(),
                              ),
                            ),
                          ),
                          ListTile(
                            title: Text(
                              'Cards worth getting',
                              style: type.bodyStrong,
                            ),
                            subtitle: Text(
                              'See if another card earns more on your own spending, after fees',
                              style: type.caption,
                            ),
                            trailing: Icon(
                              ClutchIcons.chevronRight,
                              size: Space.screen,
                              color: colors.inkSecondary,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const NewCardsScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 4,
        onSelect: widget.onNavigate == null
            ? null
            : (index) => widget.onNavigate!(ClutchNavBar.routes[index]),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.child, this.labelColor});

  final String label;
  final Widget child;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: labelColor != null
              ? context.type.caption.copyWith(color: labelColor)
              : context.type.caption,
        ),
        const SizedBox(height: Space.xxs),
        child,
      ],
    );
  }
}

class _SavingsCoachSection extends StatelessWidget {
  const _SavingsCoachSection({
    required this.state,
    required this.usefulTipIds,
    required this.onOpenTransactions,
    required this.onAnswerTip,
  });

  final CoachState state;
  final Set<String> usefulTipIds;
  final ValueChanged<SpendCategory?> onOpenTransactions;
  final Future<void> Function(CoachTip tip, bool useful) onAnswerTip;

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    if (state.unlocked && state.tips.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!state.unlocked) {
      final needsMonths = state.monthsLearned < state.monthsNeeded;
      final line = needsMonths
          ? 'Learning your spending: ${state.monthsLearned} of ${state.monthsNeeded} months'
          : '${state.categorisedPercent}% of payments have a category, ${state.categorisedNeeded}% needed. Fix categories in Transactions.';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.tight,
            ),
            child: Text('Savings coach', style: type.section),
          ),
          InsetGroup(
            children: [
              ListTile(
                title: Text(
                  line,
                  style: type.caption.copyWith(color: colors.inkSecondary),
                ),
                trailing: needsMonths
                    ? null
                    : Icon(
                        ClutchIcons.chevronRight,
                        size: Space.screen,
                        color: colors.inkSecondary,
                      ),
                onTap: needsMonths ? null : () => onOpenTransactions(null),
              ),
            ],
          ),
        ],
      );
    }

    final tips = state.tips.take(2).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Space.section),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            0,
            Space.screen,
            Space.tight,
          ),
          child: Text('Savings coach', style: type.section),
        ),
        InsetGroup(
          children: [
            for (final tip in tips)
              InkWell(
                onTap: () => onOpenTransactions(tip.category),
                child: Padding(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_categoryLabel(tip.category)} is above your usual',
                              style: type.bodyStrong,
                            ),
                          ),
                          Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xxs),
                      Text(
                        'Usually ${formatRupees(tip.usualPaise)} a month; ${tip.monthsAbove == 1 ? 'last month' : '${tip.monthsAbove} of the last 3 months'} ${formatRupees(tip.recentPaise)}.',
                        style: type.caption,
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        'Cut ${formatRupees(tip.cutPerMonthPaise)} a month → ${formatRupees(tip.savePerYearPaise)} a year',
                        style: type.section.copyWith(color: colors.positive),
                      ),
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: Space.tight,
                        runSpacing: Space.xxs,
                        children: [
                          OutlinedButton(
                            onPressed: () => onAnswerTip(tip, false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.item,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Not useful'),
                          ),
                          TextButton(
                            onPressed: usefulTipIds.contains(tip.id)
                                ? null
                                : () => onAnswerTip(tip, true),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.item,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              usefulTipIds.contains(tip.id)
                                  ? 'Marked useful'
                                  : 'Useful',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
