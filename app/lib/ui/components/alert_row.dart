import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// Severity tone for the 4px left accent dot on [AlertRow].
enum AlertSeverity {
  /// Immediate action (bill due).
  high,

  /// Needs attention (bank change, renewal fee, cap nearly used, use it soon).
  attention,

  /// Positive or informational (milestone close).
  info,
}

/// One-line title, caption, single text action, and a 4px left accent dot
/// for severity — never a coloured box (DESIGN.md §8).
class AlertRow extends StatelessWidget {
  const AlertRow({
    super.key,
    required this.title,
    required this.caption,
    required this.actionLabel,
    required this.severity,
    this.topicLabel,
    this.onAction,
  });

  static String _topicLabel(AlertTopic topic) => switch (topic) {
    AlertTopic.dueDate => 'Bill due',
    AlertTopic.statementReady => 'Statement ready',
    AlertTopic.renewalFee => 'Renewal fee',
    AlertTopic.milestoneClose => 'Milestone close',
    AlertTopic.pointsExpiring => 'Points expiring',
    AlertTopic.capNearlyUsed => 'Cap nearly used',
    AlertTopic.bankChange => 'Policy change',
    AlertTopic.autopayTomorrow => 'Autopay tomorrow',
    AlertTopic.subscriptionPriceChange => 'Subscription change',
    AlertTopic.paymentUnconfirmed => 'Confirm payment',
  };

  factory AlertRow.fromAlert(
    ClutchAlert alert, {
    Key? key,
    VoidCallback? onAction,
  }) {
    final severity = switch (alert.kind) {
      AlertKind.dueDate => AlertSeverity.high,
      AlertKind.pointsExpiring ||
      AlertKind.bankChange ||
      AlertKind.renewalFee ||
      AlertKind.capNearlyUsed => AlertSeverity.attention,
      AlertKind.milestoneClose => AlertSeverity.info,
    };
    final isCardLimit = alert.id.startsWith('limit-');
    return AlertRow(
      key: key,
      title: alert.title,
      caption: alert.body,
      actionLabel: alert.actionLabel,
      severity: severity,
      topicLabel: isCardLimit
          ? 'Card limit'
          : (alert.topic == null ? null : _topicLabel(alert.topic!)),
      onAction: onAction,
    );
  }

  final String title;
  final String caption;
  final String actionLabel;
  final AlertSeverity severity;
  final String? topicLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final dotColor = switch (severity) {
      AlertSeverity.high => colors.negative,
      AlertSeverity.attention => colors.warning,
      AlertSeverity.info => colors.positive,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.screen,
        vertical: Space.item,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: Space.tight),
            child: Container(
              width: Space.xs,
              height: Space.xs,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: Space.item),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (topicLabel != null) ...[
                  Text(
                    topicLabel!,
                    style: type.micro.copyWith(color: colors.inkSecondary),
                  ),
                  const SizedBox(height: Space.xxs),
                ],
                Text(
                  title,
                  style: type.bodyStrong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xxs),
                Text(
                  caption,
                  style: type.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                InkWell(
                  onTap: onAction,
                  borderRadius: BorderRadius.circular(Radii.control),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.touch),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 1,
                      child: Text(
                        actionLabel,
                        style: type.section.copyWith(color: colors.ink),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
