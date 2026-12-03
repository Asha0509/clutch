import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

enum MissedSavingsPeriod { thisMonth, lastMonth, last3Months }

/// Helper returning the calendar date range for [period] relative to [now].
({DateTime from, DateTime to}) missedSavingsRange(
  MissedSavingsPeriod period,
  DateTime now,
) {
  final endToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
  return switch (period) {
    MissedSavingsPeriod.thisMonth => (
      from: DateTime(now.year, now.month, 1),
      to: endToday,
    ),
    MissedSavingsPeriod.lastMonth => (
      from: DateTime(now.year, now.month - 1, 1),
      to: DateTime(now.year, now.month, 0, 23, 59, 59),
    ),
    MissedSavingsPeriod.last3Months => (
      from: DateTime(now.year, now.month - 2, 1),
      to: endToday,
    ),
  };
}

/// "Money left on the table": past spends replayed through the recommender
/// via [ClutchRepository.watchMissedSavings].
class MissedSavingsScreen extends ConsumerStatefulWidget {
  const MissedSavingsScreen({
    super.key,
    this.initialPeriod = MissedSavingsPeriod.lastMonth,
  });

  final MissedSavingsPeriod initialPeriod;

  @override
  ConsumerState<MissedSavingsScreen> createState() =>
      _MissedSavingsScreenState();
}

class _MissedSavingsScreenState extends ConsumerState<MissedSavingsScreen> {
  late MissedSavingsPeriod _period = widget.initialPeriod;

  String _periodLabel(MissedSavingsPeriod p) => switch (p) {
    MissedSavingsPeriod.thisMonth => 'This month',
    MissedSavingsPeriod.lastMonth => 'Last month',
    MissedSavingsPeriod.last3Months => 'Last 3 months',
  };

  void _shareReport(MissedSavingsReport report) {
    final lines = <String>[
      'Clutch · Money left on the table (${_periodLabel(_period)})',
      'Missed: ${formatRupees(report.missedPaise)}',
      'Earned: ${formatRupees(report.earnedPaise)} · Best possible: ${formatRupees(report.bestPaise)}',
      '${report.transactionsChecked} payments checked (estimated with today\'s caps and offers).',
      if (report.byBestMethod.isNotEmpty) ...[
        '',
        'Use these more:',
        for (final e in report.byBestMethod.entries)
          '- ${e.key}: ${formatRupees(e.value)} more',
      ],
    ];
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied summary to share.')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final now = ref.watch(clockProvider)();
    final range = missedSavingsRange(_period, now);
    final reportAsync = ref.watch(missedSavingsProvider(range));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money left on the table'),
        actions: [
          if (reportAsync.value != null)
            TextButton(
              onPressed: () => _shareReport(reportAsync.value!),
              child: const Text('Share'),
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
            child: Wrap(
              spacing: Space.tight,
              runSpacing: Space.tight,
              children: [
                for (final p in MissedSavingsPeriod.values)
                  ChoiceChip(
                    label: Text(_periodLabel(p)),
                    selected: _period == p,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
          ),
          Expanded(
            child: reportAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: OutlinedButton(
                  onPressed: () => ref.invalidate(missedSavingsProvider(range)),
                  child: const Text('Try again'),
                ),
              ),
              data: (report) {
                if (report.items.isEmpty || report.missedPaise <= 0) {
                  return ListView(
                    padding: const EdgeInsets.all(Space.screen),
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(Radii.surface),
                          border: Border.all(
                            color: colors.hairline,
                            width: Space.hairline,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(Space.screen),
                          child: Row(
                            children: [
                              Icon(
                                ClutchIcons.checkCircle,
                                color: colors.positive,
                                size: Space.lg,
                              ),
                              const SizedBox(width: Space.item),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'You picked the best card every time',
                                      style: type.bodyStrong,
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      '${report.transactionsChecked} payments checked · Estimated with today\'s caps and offers.',
                                      style: type.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }

                final ratio = report.bestPaise <= 0
                    ? 1.0
                    : (report.earnedPaise / report.bestPaise)
                          .clamp(0.0, 1.0)
                          .toDouble();
                final bestEntries = report.byBestMethod.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));

                return ListView(
                  padding: const EdgeInsets.only(bottom: Space.xl),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(Radii.surface),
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
                              Text('Left on the table', style: type.caption),
                              const SizedBox(height: Space.xxs),
                              Money(
                                report.missedPaise,
                                role: MoneyRole.hero,
                                tone: MoneyTone.negative,
                                textAlign: TextAlign.start,
                              ),
                              const SizedBox(height: Space.md),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(Radii.full),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: Space.tight,
                                  backgroundColor: colors.surfaceMuted,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colors.positive,
                                  ),
                                ),
                              ),
                              const SizedBox(height: Space.tight),
                              Text(
                                'You earned ${formatRupees(report.earnedPaise)} · best possible ${formatRupees(report.bestPaise)} · ${report.transactionsChecked} payments checked',
                                style: type.caption,
                              ),
                              const SizedBox(height: Space.xs),
                              Text(
                                "Estimated with today's caps and offers",
                                style: type.micro,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (bestEntries.isNotEmpty) ...[
                      const SizedBox(height: Space.section),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Text('Use these more', style: type.section),
                      ),
                      const SizedBox(height: Space.tight),
                      const Divider(),
                      for (final entry in bestEntries) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                            vertical: Space.item,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(entry.key, style: type.bodyStrong),
                              ),
                              Text(
                                '${formatRupees(entry.value)} more',
                                style: type.bodyStrong.copyWith(
                                  color: colors.positive,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                    const SizedBox(height: Space.section),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                      ),
                      child: Text('Payments to switch', style: type.section),
                    ),
                    const SizedBox(height: Space.tight),
                    const Divider(),
                    for (final item in report.items) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                          vertical: Space.item,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.transaction.merchant} · ${formatRupees(item.transaction.amountPaise)} · ${shortDate(item.transaction.at)}',
                              style: type.bodyStrong,
                            ),
                            const SizedBox(height: Space.xxs),
                            Text(
                              'Paid with ${item.usedMethodLabel} → ${item.bestMethodLabel} would give ${formatRupees(item.missedPaise)} more (${item.reason})',
                              style: type.caption,
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
