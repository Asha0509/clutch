import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';
import 'money.dart';

/// A single payment option row: 4px bank accent bar, card name + last 4,
/// optional "why not" caption, and right-aligned tabular ₹ value.
///
/// Sits directly on the page background inside a hairline-divided list
/// (DESIGN.md §3, §8).
class MethodRow extends StatelessWidget {
  const MethodRow({
    super.key,
    required this.option,
    this.onTap,
    this.selected = false,
  });

  final PayOption option;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final subtitle = option.whyNot ?? option.reasonLines.firstOrNull;

    return Material(
      color: selected ? colors.surfaceMuted : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Space.touch),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.screen,
              vertical: Space.item,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: Space.accentBar,
                  height: Space.lg,
                  decoration: BoxDecoration(
                    color: BankAccents.of(option.bank),
                    borderRadius: BorderRadius.circular(Radii.full),
                  ),
                ),
                const SizedBox(width: Space.item),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: option.label,
                          style: type.bodyStrong,
                          children: [
                            if (option.last4 != null &&
                                option.last4!.isNotEmpty)
                              TextSpan(
                                text: ' · ${option.last4}',
                                style: type.caption,
                              ),
                          ],
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: Space.xxs),
                        Text(
                          subtitle,
                          style: type.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Money(
                      option.valuePaise,
                      role: MoneyRole.bodyStrong,
                      tone: option.valuePaise > 0
                          ? MoneyTone.positive
                          : MoneyTone.muted,
                    ),
                    if (selected)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xxs),
                        child: Text(
                          'Selected',
                          style: type.micro.copyWith(color: colors.ink),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
