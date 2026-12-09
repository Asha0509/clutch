import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';
import 'brand_logo.dart';

/// Opens a clean, screenshot-ready, zero-PII monthly savings card that users
/// can screenshot or copy to share on WhatsApp, Reddit, or X.
Future<void> showSavingsShareSheet(
  BuildContext context, {
  required int savedThisMonthPaise,
  int? savedThisYearPaise,
  String periodLabel = 'this month',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _SavingsShareSheet(
      savedThisMonthPaise: savedThisMonthPaise,
      savedThisYearPaise: savedThisYearPaise,
      periodLabel: periodLabel,
    ),
  );
}

class _SavingsShareSheet extends StatelessWidget {
  const _SavingsShareSheet({
    required this.savedThisMonthPaise,
    required this.savedThisYearPaise,
    required this.periodLabel,
  });

  final int savedThisMonthPaise;
  final int? savedThisYearPaise;
  final String periodLabel;

  String get _shareText {
    final lines = [
      'Clutch estimates I got ${formatRupees(savedThisMonthPaise)} more from my cards $periodLabel.',
      if (savedThisYearPaise != null && savedThisYearPaise! > 0)
        'Estimated total this year: ${formatRupees(savedThisYearPaise!)}.',
      'Zero bank logins · Estimates compared with my default card.',
    ];
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Share your savings', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Zero card numbers, zero store names — screenshot this card or copy the summary.',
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
                    const SizedBox(height: Space.lg),
                    Text(
                      'Extra saved $periodLabel',
                      style: type.caption.copyWith(
                        color: ClutchColors.light.onPrimary.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      formatRupees(savedThisMonthPaise),
                      style: type.hero.copyWith(
                        color: ClutchColors.dark.positive,
                      ),
                    ),
                    if (savedThisYearPaise != null &&
                        savedThisYearPaise! > 0) ...[
                      const SizedBox(height: Space.tight),
                      Text(
                        'This year: ${formatRupees(savedThisYearPaise!)}',
                        style: type.bodyStrong.copyWith(
                          color: ClutchColors.light.onPrimary,
                        ),
                      ),
                    ],
                    const SizedBox(height: Space.lg),
                    Divider(
                      color: ClutchColors.light.onPrimary.withValues(
                        alpha: 0.16,
                      ),
                    ),
                    const SizedBox(height: Space.tight),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: ClutchColors.light.brandTeal,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: Space.tight),
                        Expanded(
                          child: Text(
                            'Estimated against my default card · Zero bank logins',
                            style: type.caption.copyWith(
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.80,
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
            const SizedBox(height: Space.md),
            FilledButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _shareText));
                Navigator.of(context).maybePop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied savings summary.')),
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
