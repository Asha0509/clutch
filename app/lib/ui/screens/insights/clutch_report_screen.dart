import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// One-page "Your Clutch report" opened from Insights: summarizes gained so
/// far, missed savings, bank changes affecting the user, per-card renewal
/// verdicts, the top card suggestion, and the next 3 concrete actions.
/// Shareable as a clean zero-PII card/summary.
class ClutchReportScreen extends ConsumerStatefulWidget {
  const ClutchReportScreen({super.key});

  @override
  ConsumerState<ClutchReportScreen> createState() => _ClutchReportScreenState();
}

class _ClutchReportScreenState extends ConsumerState<ClutchReportScreen> {
  int _days = 30;
  NewCards? _newCards;
  Map<String, RenewalAdvice> _advices = const {};
  bool _loadedExtras = false;
  String? _loadedCardIdsKey;

  Period get _period => switch (_days) {
    30 => Period.month,
    90 => Period.quarter,
    _ => Period.year,
  };

  Future<void> _loadExtras(List<UserCard> cards) async {
    final key = cards.map((c) => c.id).join(',');
    if (_loadedCardIdsKey == key && _loadedExtras) return;
    _loadedCardIdsKey = key;

    final repo = ref.read(clutchRepositoryProvider);
    NewCards? newCards;
    try {
      newCards = await repo.newCards();
    } catch (_) {
      newCards = null;
    }

    final advices = <String, RenewalAdvice>{};
    for (final c in cards) {
      try {
        final advice = await repo.renewalAdvice(c.id);
        if (advice != null) {
          advices[c.id] = advice;
        }
      } catch (_) {
        // Ignore per-card errors so the rest of the report still renders.
      }
    }

    if (!mounted) return;
    setState(() {
      _newCards = newCards;
      _advices = advices;
      _loadedExtras = true;
    });
  }

  String _historySpan(int daysKnown) {
    if (daysKnown >= 14) {
      final weeks = daysKnown ~/ 7;
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} of payments so far';
    }
    if (daysKnown > 0) {
      return '$daysKnown ${daysKnown == 1 ? 'day' : 'days'} of payments so far';
    }
    return 'Just getting started';
  }

  String _verdictLabel(RenewalVerdict verdict) => switch (verdict) {
    RenewalVerdict.free => 'No fee this year',
    RenewalVerdict.keep => 'Keep',
    RenewalVerdict.reachWaiver => 'Reach fee waiver',
    RenewalVerdict.askOrClose => 'Ask for waiver or close',
    RenewalVerdict.tooEarly => 'Too early to tell',
  };

  Color _verdictColor(RenewalVerdict verdict, ClutchColors colors) =>
      switch (verdict) {
        RenewalVerdict.free || RenewalVerdict.keep => colors.positive,
        RenewalVerdict.reachWaiver => colors.warning,
        RenewalVerdict.askOrClose => colors.negative,
        RenewalVerdict.tooEarly => colors.inkSecondary,
      };

  List<String> _buildNextActions({
    required MissedSavingsReport? missed,
    required List<FeedItem> bankChanges,
    required List<UserCard> cards,
  }) {
    final actions = <String>[];

    final topMiss = missed?.items.firstOrNull;
    if (topMiss != null) {
      actions.add(
        'Use ${topMiss.bestMethodLabel} at ${topMiss.transaction.merchant} (${topMiss.reason})',
      );
    }

    final topChange = bankChanges.firstOrNull;
    if (topChange != null) {
      final firstAction = topChange.change?.actions.firstOrNull?.title;
      actions.add(firstAction ?? topChange.title);
    }

    // Pick the most urgent card action first: askOrClose -> reachWaiver -> keep.
    UserCard? pickedCard;
    RenewalAdvice? pickedAdvice;
    for (final priority in const [
      RenewalVerdict.askOrClose,
      RenewalVerdict.reachWaiver,
      RenewalVerdict.keep,
    ]) {
      for (final card in cards) {
        final advice = _advices[card.id];
        if (advice != null && advice.verdict == priority) {
          pickedCard = card;
          pickedAdvice = advice;
          break;
        }
      }
      if (pickedCard != null) break;
    }

    if (pickedCard != null && pickedAdvice != null) {
      switch (pickedAdvice.verdict) {
        case RenewalVerdict.askOrClose:
          actions.add(
            'Ask ${pickedCard.bank} to waive the fee on ${pickedCard.label}, or close it',
          );
        case RenewalVerdict.reachWaiver:
          if (pickedAdvice.leftToWaivePaise != null) {
            actions.add(
              'Spend ${formatRupees(pickedAdvice.leftToWaivePaise!)} more on ${pickedCard.label} to waive the fee',
            );
          } else {
            actions.add('Check fee waiver progress on ${pickedCard.label}');
          }
        case RenewalVerdict.keep:
          actions.add(
            'Keep ${pickedCard.label} (${formatRupees(pickedAdvice.netPaise)} net of fees)',
          );
        case RenewalVerdict.free:
        case RenewalVerdict.tooEarly:
          break;
      }
    }

    return actions.take(3).toList();
  }

  void _openShareSheet({
    required int savedThisMonthPaise,
    required int savedPeriodPaise,
    required int missedPaise,
    required List<String> nextActions,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReportShareSheet(
        days: _days,
        savedThisMonthPaise: savedThisMonthPaise,
        savedPeriodPaise: savedPeriodPaise,
        missedPaise: missedPaise,
        nextActions: nextActions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final dashboard = ref.watch(dashboardProvider).value;
    final insights = ref.watch(insightsProvider(_period)).value;
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final feed = ref.watch(bankFeedProvider).value;

    final to = DateTime(now.year, now.month, now.day + 1);
    final from = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: _days));
    final missed = ref.watch(missedSavingsProvider((from: from, to: to))).value;

    final key = cards.map((c) => c.id).join(',');
    if (!_loadedExtras || _loadedCardIdsKey != key) {
      Future.microtask(() => _loadExtras(cards));
    }

    final colors = context.colors;
    final type = context.type;

    final savedThisMonth = dashboard?.savedThisMonthPaise ?? 0;
    final savedPeriod = insights?.savedPaise ?? 0;

    final topMissed = (missed?.items ?? const <MissedSaving>[])
        .take(3)
        .toList();
    final hasMissed =
        missed != null && (missed.missedPaise > 0 || topMissed.isNotEmpty);

    final affectedChanges = (feed?.forYou ?? const <FeedItem>[])
        .where((item) => item.impactPaisePerYear != null)
        .take(3)
        .toList();

    final cardVerdicts = <({UserCard card, RenewalAdvice advice})>[
      for (final card in cards)
        if (_advices[card.id] != null &&
            _advices[card.id]!.verdict != RenewalVerdict.tooEarly)
          (card: card, advice: _advices[card.id]!),
    ];

    final newCards = _newCards;
    final topNewCard = (newCards != null && newCards.enoughHistory)
        ? newCards.cards.firstOrNull
        : null;
    final tooLittleHistory = newCards != null && !newCards.enoughHistory;

    final nextActions = _buildNextActions(
      missed: hasMissed ? missed : null,
      bankChanges: affectedChanges,
      cards: cards,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Clutch report'),
        actions: [
          TextButton(
            onPressed: () => _openShareSheet(
              savedThisMonthPaise: savedThisMonth,
              savedPeriodPaise: savedPeriod,
              missedPaise: missed?.missedPaise ?? 0,
              nextActions: nextActions,
            ),
            child: const Text('Share'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 30, label: Text('30 days')),
                ButtonSegment(value: 90, label: Text('90 days')),
                ButtonSegment(value: 180, label: Text('180 days')),
              ],
              selected: {_days},
              onSelectionChanged: (s) => setState(() => _days = s.first),
            ),
          ),
          if (tooLittleHistory) ...[
            const SizedBox(height: Space.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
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
                  padding: const EdgeInsets.all(Space.md),
                  child: Text(
                    '${_historySpan(newCards.daysKnown)}. More sections will appear as Clutch sees more of your payments.',
                    style: type.caption,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          // 1. Gained so far
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ClutchColors.light.primary,
                borderRadius: BorderRadius.circular(Radii.surface),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.screen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gained so far',
                      style: type.caption.copyWith(
                        color: ClutchColors.light.onPrimary.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Saved this month',
                                style: type.micro.copyWith(
                                  color: ClutchColors.light.onPrimary
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                              const SizedBox(height: Space.xxs),
                              Text(
                                formatRupees(savedThisMonth),
                                style: type.hero.copyWith(
                                  color: ClutchColors.dark.positive,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Last $_days days',
                                style: type.micro.copyWith(
                                  color: ClutchColors.light.onPrimary
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                              const SizedBox(height: Space.xxs),
                              Text(
                                formatRupees(savedPeriod),
                                style: type.title.copyWith(
                                  color: ClutchColors.light.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.tight),
                    Text(
                      "Estimates from bank rules and your past payments, compared with your default card. Your bank's statement is final.",
                      style: type.micro.copyWith(
                        color: ClutchColors.light.onPrimary.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Missed
          if (hasMissed) ...[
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
                  Expanded(child: Text('Missed', style: type.section)),
                  Money(
                    missed.missedPaise,
                    role: MoneyRole.bodyStrong,
                    tone: MoneyTone.negative,
                  ),
                ],
              ),
            ),
            if (topMissed.isNotEmpty)
              InsetGroup(
                children: [
                  for (final item in topMissed)
                    ListTile(
                      title: Text(
                        item.transaction.merchant,
                        style: type.bodyStrong,
                      ),
                      subtitle: Text(
                        'Use ${item.bestMethodLabel} · ${item.reason}',
                        style: type.caption,
                      ),
                      trailing: Money(
                        item.missedPaise,
                        role: MoneyRole.bodyStrong,
                        tone: MoneyTone.negative,
                      ),
                    ),
                ],
              ),
          ],

          // 3. Bank changes that affect you
          if (affectedChanges.isNotEmpty) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                Space.tight,
              ),
              child: Text('Bank changes that affect you', style: type.section),
            ),
            InsetGroup(
              children: [
                for (final item in affectedChanges)
                  ListTile(
                    title: Text(item.title, style: type.bodyStrong),
                    subtitle: Text(
                      item.cardLabels.isNotEmpty
                          ? item.cardLabels.join(', ')
                          : (item.bank ?? item.why),
                      style: type.caption,
                    ),
                    trailing: Money(
                      item.impactPaisePerYear!,
                      role: MoneyRole.bodyStrong,
                      tone: item.impactPaisePerYear! >= 0
                          ? MoneyTone.positive
                          : MoneyTone.negative,
                      signed: true,
                      suffix: '/yr',
                    ),
                  ),
              ],
            ),
          ],

          // 4. Your cards
          if (cardVerdicts.isNotEmpty) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                Space.tight,
              ),
              child: Text('Your cards', style: type.section),
            ),
            InsetGroup(
              children: [
                for (final entry in cardVerdicts)
                  ListTile(
                    title: Text(entry.card.label, style: type.bodyStrong),
                    subtitle: Text(
                      _verdictLabel(entry.advice.verdict),
                      style: type.caption.copyWith(
                        color: _verdictColor(entry.advice.verdict, colors),
                      ),
                    ),
                    trailing: Money(
                      entry.advice.netPaise,
                      role: MoneyRole.bodyStrong,
                      tone: entry.advice.netPaise > 0
                          ? MoneyTone.positive
                          : (entry.advice.netPaise < 0
                                ? MoneyTone.negative
                                : MoneyTone.neutral),
                      signed: entry.advice.netPaise != 0,
                    ),
                  ),
              ],
            ),
          ],

          // 5. A card worth getting
          if (topNewCard != null) ...[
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
                    child: Text('A card worth getting', style: type.section),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.tight,
                      vertical: Space.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(Radii.xs),
                    ),
                    child: Text('Suggestion', style: type.micro),
                  ),
                ],
              ),
            ),
            InsetGroup(
              padding: const EdgeInsets.all(Space.md),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topNewCard.label, style: type.bodyStrong),
                    const SizedBox(height: Space.xxs),
                    Text(
                      'About ${formatRupees(topNewCard.morePaisePerYear)} more a year',
                      style: type.bodyStrong.copyWith(color: colors.positive),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      topNewCard.feeWaived
                          ? 'Fee waived at your spending · Clutch earns nothing if you take a card.'
                          : topNewCard.feePaisePerYear == 0
                          ? 'No yearly fee · Clutch earns nothing if you take a card.'
                          : 'After ${formatRupees(topNewCard.feePaisePerYear)}/yr fee · Clutch earns nothing if you take a card.',
                      style: type.caption,
                    ),
                  ],
                ),
              ],
            ),
          ],

          // 6. Next 3 things to do
          if (nextActions.isNotEmpty) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                Space.tight,
              ),
              child: Text('Next 3 things to do', style: type.section),
            ),
            InsetGroup(
              children: [
                for (var i = 0; i < nextActions.length; i++)
                  ListTile(
                    leading: CircleAvatar(
                      radius: 12,
                      backgroundColor: colors.surfaceMuted,
                      child: Text('${i + 1}', style: type.micro),
                    ),
                    title: Text(nextActions[i], style: type.body),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportShareSheet extends StatelessWidget {
  const _ReportShareSheet({
    required this.days,
    required this.savedThisMonthPaise,
    required this.savedPeriodPaise,
    required this.missedPaise,
    required this.nextActions,
  });

  final int days;
  final int savedThisMonthPaise;
  final int savedPeriodPaise;
  final int missedPaise;
  final List<String> nextActions;

  String get _shareText {
    final lines = [
      'Clutch estimates I got ${formatRupees(savedThisMonthPaise)} more from my cards this month (${formatRupees(savedPeriodPaise)} in the last $days days).',
      if (missedPaise > 0)
        'Estimated missed rewards in the last $days days: ${formatRupees(missedPaise)}.',
      if (nextActions.isNotEmpty) 'Top next step: ${nextActions.first}',
    ];
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SafeArea(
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Share your report', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Zero card numbers, zero bank logins — screenshot this card or copy the summary.',
              style: type.caption,
            ),
            const SizedBox(height: Space.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: ClutchColors.light.primary,
                borderRadius: BorderRadius.circular(Radii.surface),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      BrandAssets.reversed,
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Text(
                        'clutch.',
                        style: type.title.copyWith(
                          color: ClutchColors.light.onPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    Text(
                      'Clutch report · last $days days',
                      style: type.caption.copyWith(
                        color: ClutchColors.light.onPrimary.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      '${formatRupees(savedPeriodPaise)} est. gained',
                      style: type.hero.copyWith(
                        color: ClutchColors.dark.positive,
                      ),
                    ),
                    if (missedPaise > 0) ...[
                      const SizedBox(height: Space.xs),
                      Text(
                        '${formatRupees(missedPaise)} missed by using another card',
                        style: type.bodyStrong.copyWith(
                          color: ClutchColors.light.onPrimary,
                        ),
                      ),
                    ],
                    if (nextActions.isNotEmpty) ...[
                      const SizedBox(height: Space.md),
                      Divider(
                        color: ClutchColors.light.onPrimary.withValues(
                          alpha: 0.16,
                        ),
                      ),
                      const SizedBox(height: Space.tight),
                      Text(
                        'Next: ${nextActions.first}',
                        style: type.caption.copyWith(
                          color: ClutchColors.light.onPrimary.withValues(
                            alpha: 0.88,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            FilledButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _shareText));
                Navigator.of(context).maybePop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied report summary.')),
                );
              },
              child: const Text('Copy summary'),
            ),
          ],
        ),
      ),
    );
  }
}
