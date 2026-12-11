import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';
import 'inset_group.dart';

/// Compact notice card shown on Home and Spends when [notice] is non-null
/// ("Small payments may be missing" -> Connect Gmail, or dismiss).
class SmallPaymentsNoticeCard extends StatelessWidget {
  const SmallPaymentsNoticeCard({
    super.key,
    required this.notice,
    required this.onConnectGmail,
    required this.onDismiss,
  });

  final String notice;
  final VoidCallback onConnectGmail;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return InsetGroup(
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.tight,
        Space.xs,
        Space.md,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: Text(notice, style: type.body),
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Dismiss',
                  iconSize: Space.md,
                  color: colors.inkSecondary,
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.tight),
            FilledButton.tonal(
              onPressed: onConnectGmail,
              child: const Text('Connect Gmail'),
            ),
          ],
        ),
      ],
    );
  }
}
