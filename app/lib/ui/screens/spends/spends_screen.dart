import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/clutch_nav_bar.dart';
import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// SPEC §5 Spends dashboard:
/// Period switch (month/quarter/year) · total spend · by category (all cards) ·
/// by card (credit and debit) · month-over-month · highest/lowest expenses ·
/// top merchants · Subscriptions · Autopays/mandates · cash withdrawals · refunds.
class SpendsScreen extends ConsumerStatefulWidget {
  const SpendsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<SpendsScreen> createState() => _SpendsScreenState();
}

class _SpendsScreenState extends ConsumerState<SpendsScreen> {
  Period _period = Period.month;

  void _push(String location) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(location);
      return;
    }
    context.push(location);
  }

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    // TODO(issue #6): Switch to watchSpends(_period) once SpendsSummary lands
    // in clutch_contract; watchInsights(_period) already supplies total spend,
    // byCategory, and byCard.
    final insightsAsync = ref.watch(insightsProvider(_period));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spends'),
        actions: [
          TextButton(
            // TODO(issue #6): Replace '/transactions' with Routes.transactions.
            onPressed: () => _push('/transactions'),
            child: const Text('Transactions'),
          ),
        ],
      ),
      body: insightsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: OutlinedButton(
            onPressed: () => ref.invalidate(insightsProvider(_period)),
            child: const Text('Try again'),
          ),
        ),
        data: (summary) {
          final categories = summary.byCategory.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final cards = summary.byCard.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: SegmentedButton<Period>(
                  segments: const [
                    ButtonSegment(value: Period.month, label: Text('Month')),
                    ButtonSegment(
                      value: Period.quarter,
                      label: Text('Quarter'),
                    ),
                    ButtonSegment(value: Period.year, label: Text('Year')),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) => setState(() => _period = s.first),
                ),
              ),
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
                    padding: const EdgeInsets.all(Space.screen),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total spend', style: type.caption),
                        const SizedBox(height: Space.xxs),
                        Money(
                          summary.spendPaise,
                          role: MoneyRole.hero,
                          tone: MoneyTone.neutral,
                          textAlign: TextAlign.start,
                        ),
                        const SizedBox(height: Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Rewards earned', style: type.caption),
                                  const SizedBox(height: Space.xxs),
                                  Money(
                                    summary.rewardsPaise,
                                    role: MoneyRole.bodyStrong,
                                    tone: MoneyTone.positive,
                                    textAlign: TextAlign.start,
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Saved by Clutch', style: type.caption),
                                  const SizedBox(height: Space.xxs),
                                  Money(
                                    summary.savedPaise,
                                    role: MoneyRole.bodyStrong,
                                    tone: MoneyTone.positive,
                                    textAlign: TextAlign.start,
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
              const SizedBox(height: Space.section),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Text('By category', style: type.section),
              ),
              const SizedBox(height: Space.tight),
              if (categories.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Text(
                    'No categorised spends in this period yet.',
                    style: type.caption,
                  ),
                )
              else ...[
                const Divider(),
                for (final entry in categories) ...[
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
                            style: type.bodyStrong,
                          ),
                        ),
                        Money(
                          entry.value,
                          role: MoneyRole.bodyStrong,
                          tone: MoneyTone.neutral,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              ],
              const SizedBox(height: Space.section),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Text('By card (credit & debit)', style: type.section),
              ),
              const SizedBox(height: Space.tight),
              if (cards.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Text(
                    'No card spends recorded yet.',
                    style: type.caption,
                  ),
                )
              else ...[
                const Divider(),
                for (final entry in cards) ...[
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
                        Money(
                          entry.value,
                          role: MoneyRole.bodyStrong,
                          tone: MoneyTone.neutral,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              ],
              // TODO(issue #6): Populate month-over-month, highest & lowest
              // expenses, top merchants, subscriptions, autopays/mandates,
              // cash withdrawals, and refunds from SpendsSummary.
              const SizedBox(height: Space.section),
              _PendingSpendsSection(
                title: 'Subscriptions & autopays',
                body:
                    'Detected recurring charges, next charge dates, yearly cost '
                    'and bank e-mandates from SMS will appear here.',
              ),
              const SizedBox(height: Space.md),
              _PendingSpendsSection(
                title: 'Highest, lowest, refunds & cash withdrawals',
                body:
                    'Month-over-month comparison and expense outliers appear '
                    'automatically once bank SMS or statements are imported.',
              ),
            ],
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

class _PendingSpendsSection extends StatelessWidget {
  const _PendingSpendsSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type.section),
          const SizedBox(height: Space.xs),
          Text(body, style: type.caption),
        ],
      ),
    );
  }
}
