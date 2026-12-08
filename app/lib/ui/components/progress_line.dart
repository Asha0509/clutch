import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme/clutch_theme.dart';

/// Thin 4px progress track with label left, tabular status right
/// ("₹37,500 to go · 18 days"), and a quiet caption below (DESIGN.md §8).
class ProgressLine extends StatelessWidget {
  const ProgressLine({
    super.key,
    required this.label,
    required this.rightLabel,
    required this.progress,
    this.caption,
    this.onTrack = true,
    this.onTap,
  });

  /// Builds a [ProgressLine] directly from a [MilestoneStatus] without any
  /// money arithmetic in the UI.
  ///
  /// When [closestStyle] is true (used in Home's "Closest to a reward" list),
  /// formats the remaining target neutrally as "₹5,000 more by 31 Dec" or
  /// "2 more payments of ₹1,500+ by 31 Dec".
  factory ProgressLine.fromMilestone(
    MilestoneStatus milestone, {
    Key? key,
    required DateTime now,
    bool closestStyle = false,
    VoidCallback? onTap,
  }) {
    if (milestone.isCount) {
      final done = milestone.paymentsDone ?? 0;
      final needed = milestone.paymentsNeeded!;
      final remaining = milestone.remainingCount;
      final minPart =
          milestone.minPaymentPaise != null && milestone.minPaymentPaise! > 0
          ? ' of ${formatRupees(milestone.minPaymentPaise!)}+'
          : '';
      final payWord = remaining == 1 ? 'payment' : 'payments';
      final right = remaining == 0
          ? 'Reached'
          : closestStyle
          ? '$remaining more $payWord$minPart by ${shortDate(milestone.endsOn)}'
          : '$done of $needed payments$minPart · by ${shortDate(milestone.endsOn)}';
      final caption = remaining == 0
          ? '${milestone.rewardLabel} unlocked'
          : milestone.rewardLabel;
      return ProgressLine(
        key: key,
        label: milestone.cardLabel,
        rightLabel: right,
        progress: milestone.progress,
        caption: caption,
        onTrack: milestone.onTrack,
        onTap: onTap,
      );
    }

    if (closestStyle) {
      final right = milestone.remainingPaise == 0
          ? 'Reached'
          : '${formatRupees(milestone.remainingPaise)} more by ${shortDate(milestone.endsOn)}';
      final caption = milestone.remainingPaise == 0
          ? '${milestone.rewardLabel} unlocked'
          : milestone.rewardLabel;
      return ProgressLine(
        key: key,
        label: milestone.cardLabel,
        rightLabel: right,
        progress: milestone.progress,
        caption: caption,
        onTrack: milestone.onTrack,
        onTap: onTap,
      );
    }

    final days = daysUntil(milestone.endsOn, now);
    final right = milestone.remainingPaise == 0
        ? 'Reached'
        : '${formatRupees(milestone.remainingPaise)} to go · ${dayCount(days)}';
    final caption = milestone.remainingPaise == 0
        ? '${milestone.rewardLabel} unlocked'
        : milestone.onTrack
        ? 'On track at your pace for ${milestone.rewardLabel}'
        : milestone.weeklyNeededPaise != null
        ? '${formatRupees(milestone.weeklyNeededPaise!)}/week needed for ${milestone.rewardLabel}'
        : 'Behind pace for ${milestone.rewardLabel}';

    return ProgressLine(
      key: key,
      label: milestone.cardLabel,
      rightLabel: right,
      progress: milestone.progress,
      caption: caption,
      onTrack: milestone.onTrack,
      onTap: onTap,
    );
  }

  final String label;
  final String rightLabel;

  /// Clamped to 0..1.
  final double progress;
  final String? caption;
  final bool onTrack;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final fill = onTrack ? colors.positive : colors.warning;
    final clamped = progress.clamp(0.0, 1.0);

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.item,
              runSpacing: Space.xxs,
              children: [
                Text(label, style: type.bodyStrong),
                Text(
                  rightLabel,
                  style: type.caption.copyWith(color: colors.inkSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.tight),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.full),
            child: SizedBox(
              height: Space.xs,
              width: double.infinity,
              child: ColoredBox(
                color: colors.hairline,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: clamped),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: value,
                    child: child,
                  ),
                  child: ColoredBox(color: fill),
                ),
              ),
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: Space.tight),
            Text(
              caption!,
              style: type.caption.copyWith(
                color: onTrack ? colors.inkSecondary : colors.warning,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.control),
      child: content,
    );
  }
}
