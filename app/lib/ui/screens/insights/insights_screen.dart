import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Insights screen: savings, missed savings, at-risk value, and spend
/// breakdown by category and card.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  Period _period = Period.month;

  String _periodLabel(Period p) => switch (p) {
    Period.month => 'Month',
    Period.quarter => 'Quarter',
    Period.year => 'Year',
  };

  String _categoryLabel(SpendCategory c) {
    final raw = c.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(insightsProvider(_period));
    final alerts = ref.watch(alertsProvider).value ?? const <ClutchAlert>[];
    final policyChanges = alerts
        .where((a) => a.kind == AlertKind.bankChange)
        .toList();
    final offers = ref.watch(offersProvider).value ?? const <OfferSummary>[];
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
      appBar: AppBar(title: const Text('Insights')),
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
                              Text(
                                'Saved over default card',
                                style: type.caption,
                              ),
                              const SizedBox(height: Space.xxs),
                              Money(
                                summary.savedPaise,
                                role: MoneyRole.hero,
                                tone: summary.savedPaise > 0
                                    ? MoneyTone.positive
                                    : MoneyTone.neutral,
                                textAlign: TextAlign.start,
                              ),
                              const SizedBox(height: Space.md),
                              const Divider(),
                              const SizedBox(height: Space.item),
                              Row(
                                children: [
                                  Expanded(
                                    child: _StatCell(
                                      label: 'Spend',
                                      child: Money(
                                        summary.spendPaise,
                                        role: MoneyRole.bodyStrong,
                                        textAlign: TextAlign.start,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _StatCell(
                                      label: 'Rewards ($ratePct%)',
                                      child: Money(
                                        summary.rewardsPaise,
                                        role: MoneyRole.bodyStrong,
                                        tone: MoneyTone.positive,
                                        textAlign: TextAlign.start,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Space.item),
                              Row(
                                children: [
                                  Expanded(
                                    child: _StatCell(
                                      label: 'Missed',
                                      child: Money(
                                        summary.missedPaise,
                                        role: MoneyRole.bodyStrong,
                                        tone: summary.missedPaise > 0
                                            ? MoneyTone.negative
                                            : MoneyTone.neutral,
                                        textAlign: TextAlign.start,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _StatCell(
                                      label: 'At risk',
                                      child: Money(
                                        summary.atRiskPaise,
                                        role: MoneyRole.bodyStrong,
                                        tone: summary.atRiskPaise > 0
                                            ? MoneyTone.negative
                                            : MoneyTone.neutral,
                                        textAlign: TextAlign.start,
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
                    if (policyChanges.isNotEmpty) ...[
                      const SizedBox(height: Space.section),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Text('Policy changes', style: type.section),
                      ),
                      const SizedBox(height: Space.tight),
                      const Divider(),
                      for (final alert in policyChanges) ...[
                        AlertRow.fromAlert(
                          alert,
                          onAction: () => push(alert.deepLink),
                        ),
                        const Divider(),
                      ],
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
                    if (offers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Text(
                          'Active merchant discounts for your cards will appear here.',
                          style: type.caption,
                        ),
                      )
                    else ...[
                      const Divider(),
                      for (final offer in offers.take(4)) ...[
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                          ),
                          title: Text(offer.merchant, style: type.bodyStrong),
                          subtitle: Text(
                            '${offer.headline} · ends ${shortDate(offer.validTo)}',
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
                        const Divider(),
                      ],
                    ],
                    const SizedBox(height: Space.section),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Recommendations', style: type.section),
                          const SizedBox(height: Space.xs),
                          // TODO(issue #6): Populate move-spend, keep/downgrade,
                          // and better-card suggestions from recommendations().
                          Text(
                            'Spend-move suggestions, keep/downgrade checks and '
                            'better-fit card ideas for your spending pattern '
                            'will appear here.',
                            style: type.caption,
                          ),
                        ],
                      ),
                    ),
                    if (summary.byCategory.isNotEmpty) ...[
                      const SizedBox(height: Space.section),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Text('By category', style: type.section),
                      ),
                      const SizedBox(height: Space.tight),
                      const Divider(),
                      for (final entry in summary.byCategory.entries) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                            vertical: Space.item,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _categoryLabel(entry.key),
                                  style: type.body,
                                ),
                              ),
                              Money(entry.value, role: MoneyRole.bodyStrong),
                            ],
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                    if (summary.byCard.isNotEmpty) ...[
                      const SizedBox(height: Space.section),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                        ),
                        child: Text('By card', style: type.section),
                      ),
                      const SizedBox(height: Space.tight),
                      const Divider(),
                      for (final entry in summary.byCard.entries) ...[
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
                              Money(entry.value, role: MoneyRole.bodyStrong),
                            ],
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                  ],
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
  const _StatCell({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.type.caption),
        const SizedBox(height: Space.xxs),
        child,
      ],
    );
  }
}
