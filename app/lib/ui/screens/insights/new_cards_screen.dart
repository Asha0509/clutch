import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// "Cards worth getting", opened from Insights. Loads [ClutchRepository.newCards]
/// only when this screen opens (not on Insights itself).
class NewCardsScreen extends ConsumerStatefulWidget {
  const NewCardsScreen({super.key});

  @override
  ConsumerState<NewCardsScreen> createState() => _NewCardsScreenState();
}

class _NewCardsScreenState extends ConsumerState<NewCardsScreen> {
  Future<NewCards>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = ref.read(clutchRepositoryProvider).newCards();
    });
  }

  String _categoryLabel(SpendCategory c) =>
      c.name[0].toUpperCase() + c.name.substring(1);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Cards worth getting')),
      body: FutureBuilder<NewCards>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Could not check card suggestions right now.',
                    style: type.bodyStrong,
                  ),
                  const SizedBox(height: Space.tight),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final data = snap.data!;

          if (!data.enoughHistory) {
            final enoughDays = data.daysKnown >= data.daysNeeded;
            final progress = data.daysNeeded <= 0
                ? 0.0
                : (data.daysKnown / data.daysNeeded).clamp(0.0, 1.0);
            return ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                InsetGroup(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(Space.screen),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          enoughDays
                              ? 'Clutch needs a few more payments'
                              : 'Clutch needs about two months of payments',
                          style: type.title,
                        ),
                        const SizedBox(height: Space.tight),
                        if (!enoughDays) ...[
                          Text(
                            '${data.daysKnown} of ${data.daysNeeded} days recorded',
                            style: type.caption,
                          ),
                          const SizedBox(height: Space.xs),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(Radii.full),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: Space.xs,
                              backgroundColor: colors.hairline,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                colors.primary,
                              ),
                            ),
                          ),
                        ] else
                          Text(
                            'Keep logging spends or importing statements so Clutch can compare cards accurately.',
                            style: type.caption,
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                Text(
                  'Clutch earns nothing if you take a card. The bank decides who gets one.',
                  style: type.caption,
                ),
              ],
            );
          }

          if (data.cards.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                InsetGroup(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(Space.screen),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your own cards are already good for how you spend.',
                          style: type.title,
                        ),
                        const SizedBox(height: Space.tight),
                        Text(
                          "From ${data.paymentsChecked} payments in the last ${data.daysKnown} days. Offers and joining gifts aren't counted.",
                          style: type.caption,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                Text(
                  'Clutch earns nothing if you take a card. The bank decides who gets one.',
                  style: type.caption,
                ),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.xl,
            ),
            children: [
              Text(
                "From ${data.paymentsChecked} payments in the last ${data.daysKnown} days. Offers and joining gifts aren't counted.",
                style: type.caption,
              ),
              const SizedBox(height: Space.md),
              for (var i = 0; i < data.cards.length; i++) ...[
                if (i > 0) const SizedBox(height: Space.md),
                _NewCardTile(
                  card: data.cards[i],
                  categoryLabel: _categoryLabel,
                  onOpenLink: (url) => openBankLink(
                    context,
                    ref.read(clutchRepositoryProvider),
                    url,
                  ),
                ),
              ],
              const SizedBox(height: Space.lg),
              Text(
                'Clutch earns nothing if you take a card. The bank decides who gets one.',
                style: type.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NewCardTile extends StatelessWidget {
  const _NewCardTile({
    required this.card,
    required this.categoryLabel,
    required this.onOpenLink,
  });

  final NewCard card;
  final String Function(SpendCategory) categoryLabel;
  final ValueChanged<Uri> onOpenLink;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    final feeValue = card.feePaisePerYear == 0
        ? (card.feeWaived ? 'Fee waived at your spending' : 'No yearly fee')
        : formatRupees(card.feePaisePerYear);

    return InsetGroup(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(Space.screen),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.label, style: type.title),
            const SizedBox(height: Space.xxs),
            Text(
              'About ${formatRupees(card.netPaisePerYear)} more a year',
              style: type.bodyStrong.copyWith(color: colors.positive),
            ),
            const SizedBox(height: Space.md),
            const Divider(height: 1),
            const SizedBox(height: Space.tight),
            _WorkingRow(
              label: 'Rewards above your own cards',
              value: formatRupees(card.morePaisePerYear),
            ),
            const SizedBox(height: Space.xs),
            _WorkingRow(label: 'Yearly fee (with GST)', value: feeValue),
            if (card.joiningFeePaise != 0) ...[
              const SizedBox(height: Space.xs),
              _WorkingRow(
                label: 'One-time joining fee',
                value: formatRupees(card.joiningFeePaise),
              ),
            ],
            if (card.bestFor.isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              _WorkingRow(
                label: 'Best for',
                value: card.bestFor.map(categoryLabel).join(', '),
              ),
            ],
            const SizedBox(height: Space.md),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.tight,
              runSpacing: Space.xxs,
              children: [
                Text(
                  'Checked on ${shortDate(card.checkedAt)}',
                  style: type.caption,
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => onOpenLink(card.sourceUrl),
                  child: const Text("Read it on the bank's site"),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _WorkingRow extends StatelessWidget {
  const _WorkingRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: type.caption)),
        const SizedBox(width: Space.md),
        Flexible(
          child: Text(value, style: type.bodyStrong, textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
