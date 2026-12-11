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
import '../settings/gmail_consent_sheet.dart';
import 'emis_screen.dart';

enum _SpendsPeriod { month, quarter, year, custom }

/// SPEC §5 Spends dashboard powered by [ClutchRepository.watchSpends],
/// [ClutchRepository.watchSubscriptions], and [ClutchRepository.watchAutopays].
class SpendsScreen extends ConsumerStatefulWidget {
  const SpendsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<SpendsScreen> createState() => _SpendsScreenState();
}

class _SpendsScreenState extends ConsumerState<SpendsScreen> {
  _SpendsPeriod _period = _SpendsPeriod.month;
  DateTimeRange? _customRange;

  void _push(String location) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(location);
      return;
    }
    context.push(location);
  }

  ({DateTime from, DateTime to, DateTime prevFrom, DateTime prevTo}) _ranges(
    DateTime now,
  ) {
    final end = DateTime(now.year, now.month, now.day + 1);
    final qStartMonth = (now.month - 1) ~/ 3 * 3 + 1;
    return switch (_period) {
      _SpendsPeriod.month => (
        from: DateTime(now.year, now.month, 1),
        to: end,
        prevFrom: DateTime(now.year, now.month - 1, 1),
        prevTo: DateTime(now.year, now.month, 1),
      ),
      _SpendsPeriod.quarter => (
        from: DateTime(now.year, qStartMonth, 1),
        to: end,
        prevFrom: DateTime(now.year, qStartMonth - 3, 1),
        prevTo: DateTime(now.year, qStartMonth, 1),
      ),
      _SpendsPeriod.year => (
        from: DateTime(now.year, 1, 1),
        to: end,
        prevFrom: DateTime(now.year - 1, 1, 1),
        prevTo: DateTime(now.year, 1, 1),
      ),
      _SpendsPeriod.custom => () {
        final range =
            _customRange ??
            DateTimeRange(
              start: DateTime(
                now.year,
                now.month,
                now.day,
              ).subtract(const Duration(days: 30)),
              end: DateTime(now.year, now.month, now.day),
            );
        final start = DateTime(
          range.start.year,
          range.start.month,
          range.start.day,
        );
        final exclusiveEnd = DateTime(
          range.end.year,
          range.end.month,
          range.end.day + 1,
        );
        final span = exclusiveEnd.difference(start);
        return (
          from: start,
          to: exclusiveEnd,
          prevFrom: start.subtract(span),
          prevTo: start,
        );
      }(),
    };
  }

  Future<void> _openAddSubscription(DateTime now) async {
    final cards = ref.read(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.read(accountsProvider).value ?? const <BankAccount>[];
    final repo = ref.read(clutchRepositoryProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AddSubscriptionSheet(
        cards: cards,
        accounts: accounts,
        now: now,
        onAdd: repo.addSubscription,
      ),
    );
  }

  Future<void> _removeSubscription(Subscription sub) async {
    await ref.read(clutchRepositoryProvider).removeSubscription(sub.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed ${sub.merchant} from subscriptions.')),
    );
  }

  Future<void> _answerSubscription(Subscription sub, bool stillUsing) async {
    await ref
        .read(clutchRepositoryProvider)
        .answerSubscription(sub.id, stillUsing: stillUsing);
    ref.invalidate(subscriptionsProvider);
  }

  Future<void> _openFixedMerchantsSheet(
    List<MerchantTotal> fixedMerchants,
    ({DateTime from, DateTime to, DateTime prevFrom, DateTime prevTo}) ranges,
  ) async {
    final repo = ref.read(clutchRepositoryProvider);
    final type = context.type;
    final visible = [...fixedMerchants];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => SafeArea(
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
                    Expanded(child: Text('Fixed spending', style: type.title)),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).maybePop(),
                      tooltip: 'Close',
                      icon: const Icon(ClutchIcons.close),
                    ),
                  ],
                ),
                Text(
                  'Rent, insurance, education, subscriptions, autopays, EMIs and merchants you marked as fixed.',
                  style: type.caption,
                ),
                const SizedBox(height: Space.md),
                if (visible.isEmpty)
                  Text('No fixed merchants in this period.', style: type.body)
                else
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.item),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  visible[i].merchant,
                                  style: type.bodyStrong,
                                ),
                                Text(
                                  formatRupees(visible[i].totalPaise),
                                  style: type.caption,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final merchant = visible[i].merchant;
                              await repo.setFixedSpend(merchant, false);
                              ref.invalidate(
                                spendsProvider((
                                  from: ranges.from,
                                  to: ranges.to,
                                )),
                              );
                              if (!sheetCtx.mounted) return;
                              setSheetState(() {
                                visible.removeWhere(
                                  (m) => m.merchant == merchant,
                                );
                              });
                            },
                            child: const Text('Count as variable'),
                          ),
                        ],
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCardBreakdownSheet(
    String cardLabel,
    Map<SpendCategory, int> byCategory,
  ) async {
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = entries.isEmpty
        ? 0
        : entries.map((e) => e.value).fold<int>(0, (a, b) => b > a ? b : a);
    final type = context.type;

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
                  Expanded(child: Text(cardLabel, style: type.title)),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              Text('Spending by category on this card', style: type.caption),
              const SizedBox(height: Space.md),
              if (entries.isEmpty)
                Text('No category breakdown for this period.', style: type.body)
              else
                InsetGroup(
                  margin: EdgeInsets.zero,
                  children: [
                    for (final entry in entries)
                      _AmountListRow(
                        title: _categoryLabel(entry.key),
                        amountPaise: entry.value,
                        barRatio: maxVal > 0 && entry.value > 0
                            ? entry.value / maxVal
                            : null,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _tagLabel(SpendTag tag) => switch (tag) {
    SpendTag.personal => 'Personal',
    SpendTag.work => 'Work',
    SpendTag.savings => 'Savings',
  };

  Future<void> _pickCustomRange(DateTime now) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange:
          _customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            end: now,
          ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = picked;
      _period = _SpendsPeriod.custom;
    });
  }

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  String _cadenceLabel(Cadence c) => switch (c) {
    Cadence.weekly => 'Weekly',
    Cadence.monthly => 'Monthly',
    Cadence.quarterly => 'Quarterly',
    Cadence.yearly => 'Yearly',
  };

  String _monthLabel(DateTime m) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${names[m.month - 1]} ${m.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final now = ref.watch(clockProvider)();
    final ranges = _ranges(now);
    final spendsAsync = ref.watch(
      spendsProvider((from: ranges.from, to: ranges.to)),
    );
    final prevSpends = ref
        .watch(spendsProvider((from: ranges.prevFrom, to: ranges.prevTo)))
        .value;
    final subscriptions =
        ref.watch(subscriptionsProvider).value ?? const <Subscription>[];
    final autopays = ref.watch(autopaysProvider).value ?? const <Autopay>[];
    final paymentQuestions =
        ref.watch(paymentQuestionsProvider).value ?? const <PaymentQuestion>[];
    final smallPaymentsNotice = ref.watch(smallPaymentsNoticeProvider).value;
    final isLite = ref.watch(isLiteBuildProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spends'),
        actions: [
          TextButton(
            onPressed: () => _push(Routes.transactions),
            child: const Text('Transactions'),
          ),
        ],
      ),
      body: spendsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: OutlinedButton(
            onPressed: () => ref.invalidate(
              spendsProvider((from: ranges.from, to: ranges.to)),
            ),
            child: const Text('Try again'),
          ),
        ),
        data: (summary) {
          final categories = summary.byCategory.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final methods = summary.byMethod.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          var maxMonth = 0;
          for (final m in summary.byMonth) {
            if (m.totalPaise > maxMonth) maxMonth = m.totalPaise;
          }

          return RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.lightImpact();
              ref.invalidate(
                spendsProvider((from: ranges.from, to: ranges.to)),
              );
              ref.invalidate(subscriptionsProvider);
              ref.invalidate(autopaysProvider);
            },
            child: ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Wrap(
                    spacing: Space.tight,
                    runSpacing: Space.tight,
                    children: [
                      for (final p in const [
                        (_SpendsPeriod.month, 'Month'),
                        (_SpendsPeriod.quarter, 'Quarter'),
                        (_SpendsPeriod.year, 'Year'),
                      ])
                        ChoiceChip(
                          label: Text(p.$2),
                          selected: _period == p.$1,
                          onSelected: (_) => setState(() => _period = p.$1),
                        ),
                      ChoiceChip(
                        label: Text(
                          _period == _SpendsPeriod.custom &&
                                  _customRange != null
                              ? '${shortDate(_customRange!.start)} – ${shortDate(_customRange!.end)}'
                              : 'Custom',
                        ),
                        selected: _period == _SpendsPeriod.custom,
                        onSelected: (_) => _pickCustomRange(now),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.md),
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
                          Text(
                            'Total spend',
                            style: type.caption.copyWith(
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.72,
                              ),
                            ),
                          ),
                          const SizedBox(height: Space.xxs),
                          Text(
                            formatRupees(summary.totalPaise),
                            style: type.hero.copyWith(
                              color: ClutchColors.light.onPrimary,
                            ),
                          ),
                          if (summary.refundsPaise > 0) ...[
                            const SizedBox(height: Space.xs),
                            Text(
                              '${formatRupees(summary.spentPaise)} spent · ${formatRupees(summary.refundsPaise)} refunded',
                              style: type.caption.copyWith(
                                color: ClutchColors.light.onPrimary.withValues(
                                  alpha: 0.84,
                                ),
                              ),
                            ),
                            if (summary.refundsPaise > summary.spentPaise) ...[
                              const SizedBox(height: Space.xxs),
                              Text(
                                'More came back than you spent this period (refunds for earlier purchases)',
                                style: type.caption.copyWith(
                                  color: ClutchColors.light.onPrimary
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ],
                          if (prevSpends != null) ...[
                            const SizedBox(height: Space.xs),
                            Text(
                              'Previous period: ${formatRupees(prevSpends.totalPaise)}',
                              style: type.caption.copyWith(
                                color: ClutchColors.light.onPrimary.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: Space.md),
                          Divider(
                            color: ClutchColors.light.onPrimary.withValues(
                              alpha: 0.14,
                            ),
                          ),
                          const SizedBox(height: Space.tight),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Refunds',
                                      style: type.caption.copyWith(
                                        color: ClutchColors.light.onPrimary
                                            .withValues(alpha: 0.68),
                                      ),
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      formatRupees(summary.refundsPaise),
                                      style: type.bodyStrong.copyWith(
                                        color: ClutchColors.dark.positive,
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
                                      'Cash withdrawals',
                                      style: type.caption.copyWith(
                                        color: ClutchColors.light.onPrimary
                                            .withValues(alpha: 0.68),
                                      ),
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      formatRupees(
                                        summary.cashWithdrawalsPaise,
                                      ),
                                      style: type.bodyStrong.copyWith(
                                        color: ClutchColors.light.onPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (paymentQuestions.isNotEmpty) ...[
                  const SizedBox(height: Space.md),
                  CheckPaymentsCard(
                    count: paymentQuestions.length,
                    onTap: () => showPaymentQuestionsSheet(context),
                  ),
                ],
                if (smallPaymentsNotice != null &&
                    smallPaymentsNotice.isNotEmpty) ...[
                  const SizedBox(height: Space.md),
                  SmallPaymentsNoticeCard(
                    notice: smallPaymentsNotice,
                    onConnectGmail: () async {
                      await showGmailConsentSheet(context, ref);
                      ref.invalidate(smallPaymentsNoticeProvider);
                    },
                    onDismiss: () async {
                      await ref
                          .read(clutchRepositoryProvider)
                          .dismissSmallPaymentsNotice();
                      ref.invalidate(smallPaymentsNoticeProvider);
                    },
                  ),
                ],
                if (summary.totalPaise == 0 &&
                    summary.spentPaise == 0 &&
                    summary.refundsPaise == 0 &&
                    categories.isEmpty &&
                    methods.isEmpty) ...[
                  const SizedBox(height: Space.md),
                  InsetGroup(
                    padding: const EdgeInsets.all(Space.screen),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('No spends tracked yet', style: type.bodyStrong),
                          const SizedBox(height: Space.xs),
                          Text(
                            isLite
                                ? 'Import a statement PDF or add a spend by hand to see where your money goes.'
                                : 'Allow bank SMS to see where your money goes, or add a spend by hand.',
                            style: type.caption,
                          ),
                          const SizedBox(height: Space.md),
                          Wrap(
                            spacing: Space.tight,
                            runSpacing: Space.tight,
                            children: [
                              FilledButton(
                                onPressed: () => _push(Routes.settings),
                                child: Text(
                                  isLite
                                      ? 'Import statement PDF'
                                      : 'Allow bank SMS',
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => _push(Routes.transactions),
                                child: const Text('Add a spend by hand'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                if (summary.fixedPaise != 0 || summary.variablePaise != 0) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Fixed & variable'),
                  InsetGroup(
                    children: [
                      _AmountListRow(
                        title: 'Fixed',
                        subtitle: summary.fixedMerchants.isNotEmpty
                            ? 'Tap to review fixed merchants'
                            : null,
                        amountPaise: summary.fixedPaise,
                        barRatio:
                            summary.totalPaise > 0 && summary.fixedPaise > 0
                            ? summary.fixedPaise / summary.totalPaise
                            : null,
                        onTap: summary.fixedMerchants.isNotEmpty
                            ? () => _openFixedMerchantsSheet(
                                summary.fixedMerchants,
                                ranges,
                              )
                            : null,
                      ),
                      _AmountListRow(
                        title: 'Variable',
                        amountPaise: summary.variablePaise,
                        barRatio:
                            summary.totalPaise > 0 && summary.variablePaise > 0
                            ? summary.variablePaise / summary.totalPaise
                            : null,
                      ),
                    ],
                  ),
                ],
                if (summary.byTag.entries.any(
                  (e) => e.key != SpendTag.personal && e.value != 0,
                )) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Work, personal & savings'),
                  InsetGroup(
                    children: [
                      for (final entry in summary.byTag.entries)
                        _AmountListRow(
                          title: _tagLabel(entry.key),
                          amountPaise: entry.value,
                          barRatio: summary.totalPaise > 0 && entry.value > 0
                              ? entry.value / summary.totalPaise
                              : null,
                        ),
                    ],
                  ),
                ],
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'By category'),
                  InsetGroup(
                    children: [
                      for (final entry in categories)
                        _AmountListRow(
                          title: _categoryLabel(entry.key),
                          amountPaise: entry.value,
                          barRatio:
                              categories.first.value > 0 && entry.value > 0
                              ? entry.value / categories.first.value
                              : null,
                        ),
                    ],
                  ),
                ],
                if (methods.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'By card (credit & debit)'),
                  InsetGroup(
                    children: [
                      for (final entry in methods)
                        _AmountListRow(
                          title: entry.key,
                          subtitle:
                              summary.byMethodCategory[entry.key]?.isNotEmpty ==
                                  true
                              ? 'Tap for categories'
                              : null,
                          amountPaise: entry.value,
                          barRatio: methods.first.value > 0 && entry.value > 0
                              ? entry.value / methods.first.value
                              : null,
                          onTap:
                              summary.byMethodCategory[entry.key]?.isNotEmpty ==
                                  true
                              ? () => _openCardBreakdownSheet(
                                  entry.key,
                                  summary.byMethodCategory[entry.key]!,
                                )
                              : null,
                        ),
                    ],
                  ),
                ],
                if (summary.byMonth.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Month by month'),
                  InsetGroup(
                    children: [
                      for (final m in summary.byMonth)
                        _AmountListRow(
                          title: _monthLabel(m.month),
                          amountPaise: m.totalPaise,
                          barRatio: maxMonth > 0 ? m.totalPaise / maxMonth : 0,
                        ),
                    ],
                  ),
                ],
                if (summary.highest.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Highest expenses'),
                  InsetGroup(
                    children: [
                      for (final tx in summary.highest.take(3))
                        _AmountListRow(
                          title: tx.merchant,
                          subtitle:
                              '${_categoryLabel(tx.category)} · ${shortDate(tx.at)}',
                          amountPaise: tx.amountPaise,
                        ),
                    ],
                  ),
                ],
                if (summary.lowest.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Lowest expenses'),
                  InsetGroup(
                    children: [
                      for (final tx in summary.lowest.take(3))
                        _AmountListRow(
                          title: tx.merchant,
                          subtitle:
                              '${_categoryLabel(tx.category)} · ${shortDate(tx.at)}',
                          amountPaise: tx.amountPaise,
                        ),
                    ],
                  ),
                ],
                if (summary.topMerchants.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  const _SectionHeader(title: 'Top merchants'),
                  InsetGroup(
                    children: [
                      for (final m in summary.topMerchants.take(5))
                        _AmountListRow(
                          title: m.merchant,
                          subtitle:
                              '${m.count} ${m.count == 1 ? 'payment' : 'payments'}',
                          amountPaise: m.totalPaise,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: Space.section),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    0,
                    Space.screen,
                    Space.tight,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Subscriptions', style: type.section),
                      ),
                      if (summary.subscriptionsYearlyPaise > 0) ...[
                        Text(
                          '${formatRupees(summary.subscriptionsYearlyPaise)}/yr',
                          style: type.caption,
                        ),
                        const SizedBox(width: Space.tight),
                      ],
                      TextButton(
                        onPressed: () => _openAddSubscription(now),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
                if (subscriptions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Text(
                      'No recurring subscriptions detected yet.',
                      style: type.caption,
                    ),
                  )
                else
                  InsetGroup(
                    children: [
                      for (final sub in subscriptions)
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
                                  Expanded(
                                    child: Text(
                                      sub.merchant,
                                      style: type.bodyStrong,
                                    ),
                                  ),
                                  Money(
                                    sub.amountPaise,
                                    role: MoneyRole.bodyStrong,
                                  ),
                                ],
                              ),
                              const SizedBox(height: Space.xxs),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${_cadenceLabel(sub.cadence)} · Next ${shortDate(sub.nextChargeOn)} · ${formatRupees(sub.yearlyCostPaise)}/yr',
                                      style: type.caption,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _removeSubscription(sub),
                                    child: const Text('Hide'),
                                  ),
                                ],
                              ),
                              if (sub.stillUsing == null) ...[
                                const SizedBox(height: Space.xs),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Still using it?',
                                        style: type.bodyStrong,
                                      ),
                                    ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _answerSubscription(sub, true),
                                      child: const Text('Yes'),
                                    ),
                                    const SizedBox(width: Space.xs),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _answerSubscription(sub, false),
                                      child: const Text('No'),
                                    ),
                                  ],
                                ),
                              ] else if (sub.stillUsing == false) ...[
                                const SizedBox(height: Space.xs),
                                Text(
                                  'Stopping it saves ${formatRupees(sub.yearlyCostPaise)} a year',
                                  style: type.bodyStrong.copyWith(
                                    color: colors.positive,
                                  ),
                                ),
                                if (sub.cancelTip != null) ...[
                                  const SizedBox(height: Space.xxs),
                                  Text(
                                    sub.cancelTip!,
                                    style: type.caption.copyWith(
                                      color: colors.ink,
                                    ),
                                  ),
                                ],
                              ] else if (sub.cancelTip != null) ...[
                                const SizedBox(height: Space.xxs),
                                Text(
                                  sub.cancelTip!,
                                  style: type.caption.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: Space.section),
                const _SectionHeader(title: 'EMIs'),
                InsetGroup(
                  children: [
                    ListTile(
                      title: Text(
                        summary.emiMonthlyPaise > 0
                            ? '${formatRupees(summary.emiMonthlyPaise)} a month'
                            : 'Track running EMIs',
                        style: type.bodyStrong,
                      ),
                      subtitle: const Text(
                        "EMIs aren't added to your spending. Their payments are already in it.",
                      ),
                      trailing: Icon(
                        ClutchIcons.chevronRight,
                        size: Space.screen,
                        color: colors.inkSecondary,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EmisScreen(
                            emiMonthlyPaise: summary.emiMonthlyPaise,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.section),
                const _SectionHeader(title: 'Autopays & mandates'),
                if (autopays.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Text(
                      'No active bank e-mandates detected yet.',
                      style: type.caption,
                    ),
                  )
                else
                  InsetGroup(
                    children: [
                      for (final ap in autopays)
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
                                    Text(ap.payee, style: type.bodyStrong),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      [
                                        ap.status.name[0].toUpperCase() +
                                            ap.status.name.substring(1),
                                        if (ap.cadence != null)
                                          _cadenceLabel(ap.cadence!),
                                        if (ap.nextDebitOn != null)
                                          'Next ${shortDate(ap.nextDebitOn!)}',
                                      ].join(' · '),
                                      style: type.caption,
                                    ),
                                  ],
                                ),
                              ),
                              if (ap.maxAmountPaise != null)
                                Text(
                                  'Up to ${formatRupees(ap.maxAmountPaise!)}',
                                  style: type.caption.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 1,
        onSelect: widget.onNavigate == null
            ? null
            : (index) => widget.onNavigate!(ClutchNavBar.routes[index]),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        0,
        Space.screen,
        Space.tight,
      ),
      child: Text(title, style: context.type.section),
    );
  }
}

class _AmountListRow extends StatelessWidget {
  const _AmountListRow({
    required this.title,
    required this.amountPaise,
    this.subtitle,
    this.barRatio,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final int amountPaise;
  final double? barRatio;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final ratio = amountPaise > 0 ? barRatio?.clamp(0.0, 1.0) : null;

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.item,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: type.bodyStrong),
                    if (subtitle != null) ...[
                      const SizedBox(height: Space.xxs),
                      Text(subtitle!, style: type.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.md),
              Money(amountPaise, role: MoneyRole.bodyStrong),
              if (onTap != null) ...[
                const SizedBox(width: Space.xs),
                Icon(
                  ClutchIcons.chevronRight,
                  size: Space.screen,
                  color: colors.inkSecondary,
                ),
              ],
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: Space.tight),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.full),
              child: SizedBox(
                height: Space.xs,
                width: double.infinity,
                child: ColoredBox(
                  color: colors.hairline,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: ratio),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: value,
                      child: child,
                    ),
                    child: ColoredBox(
                      color: colors.primary.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

class _AddSubscriptionSheet extends StatefulWidget {
  const _AddSubscriptionSheet({
    required this.cards,
    required this.accounts,
    required this.now,
    required this.onAdd,
  });

  final List<UserCard> cards;
  final List<BankAccount> accounts;
  final DateTime now;
  final Future<void> Function(Subscription s) onAdd;

  @override
  State<_AddSubscriptionSheet> createState() => _AddSubscriptionSheetState();
}

class _AddSubscriptionSheetState extends State<_AddSubscriptionSheet> {
  final _merchant = TextEditingController();
  final _amount = TextEditingController();
  Cadence _cadence = Cadence.monthly;
  SpendCategory _category = SpendCategory.entertainment;
  late DateTime _nextCharge = widget.now;
  late String _methodId = _methodOptions.isEmpty
      ? 'manual'
      : _methodOptions.first.id;
  bool _saving = false;
  String? _error;

  List<({String id, String label})> get _methodOptions => [
    for (final c in widget.cards) (id: c.id, label: c.label),
    for (final a in widget.accounts) ...[
      if (a.upiEnabled) (id: '${a.id}:upi', label: '${a.label} · UPI'),
      if (a.hasDebitCard)
        (id: '${a.id}:debit', label: '${a.label} · debit card'),
      (id: '${a.id}:netbanking', label: '${a.label} · net banking'),
    ],
  ];

  @override
  void dispose() {
    _merchant.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextCharge,
      firstDate: DateTime(widget.now.year - 1),
      lastDate: DateTime(widget.now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() => _nextCharge = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _merchant.text.trim();
    final amt = double.tryParse(_amount.text.trim());
    if (name.isEmpty || amt == null || amt <= 0) {
      setState(() => _error = 'Enter a service name and amount in rupees.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onAdd(
        Subscription(
          id: 'manual-sub-${DateTime.now().microsecondsSinceEpoch}',
          merchant: name,
          amountPaise: (amt * 100).round(),
          cadence: _cadence,
          nextChargeOn: _nextCharge,
          methodId: _methodId,
          category: _category,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save subscription. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Add subscription', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _merchant,
              decoration: const InputDecoration(
                labelText: 'Service name',
                hintText: 'Netflix, Spotify, Gym…',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount (₹)'),
            ),
            const SizedBox(height: Space.item),
            DropdownButtonFormField<Cadence>(
              initialValue: _cadence,
              decoration: const InputDecoration(labelText: 'Billing cycle'),
              items: const [
                DropdownMenuItem(value: Cadence.weekly, child: Text('Weekly')),
                DropdownMenuItem(
                  value: Cadence.monthly,
                  child: Text('Monthly'),
                ),
                DropdownMenuItem(
                  value: Cadence.quarterly,
                  child: Text('Quarterly'),
                ),
                DropdownMenuItem(value: Cadence.yearly, child: Text('Yearly')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _cadence = v);
              },
            ),
            const SizedBox(height: Space.item),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Next charge date'),
              subtitle: Text(shortDate(_nextCharge)),
              trailing: TextButton(
                onPressed: _pickDate,
                child: const Text('Change'),
              ),
            ),
            DropdownButtonFormField<SpendCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in SpendCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Text(c.name[0].toUpperCase() + c.name.substring(1)),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            if (_methodOptions.isNotEmpty) ...[
              const SizedBox(height: Space.item),
              DropdownButtonFormField<String>(
                initialValue: _methodOptions.any((m) => m.id == _methodId)
                    ? _methodId
                    : _methodOptions.first.id,
                decoration: const InputDecoration(labelText: 'Charged to'),
                items: [
                  for (final m in _methodOptions)
                    DropdownMenuItem(value: m.id, child: Text(m.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _methodId = v);
                },
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: context.colors.negative),
              ),
            ],
            const SizedBox(height: Space.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Save subscription'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
