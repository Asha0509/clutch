import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme/clutch_theme.dart';
import 'inset_group.dart';

/// Card shown on Home and Spends when Clutch has doubtful payments to confirm.
/// Renders nothing when [count] is 0.
class CheckPaymentsCard extends StatelessWidget {
  const CheckPaymentsCard({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final colors = context.colors;
    final type = context.type;

    return InsetGroup(
      children: [
        ListTile(
          leading: Container(
            width: Space.tight,
            height: Space.tight,
            decoration: BoxDecoration(
              color: colors.warning,
              shape: BoxShape.circle,
            ),
          ),
          minLeadingWidth: Space.md,
          title: Text('Check these payments ($count)', style: type.bodyStrong),
          subtitle: Text(
            count == 1
                ? 'Quick question so your totals stay right'
                : 'Quick questions so your totals stay right',
            style: type.caption,
          ),
          trailing: Icon(
            ClutchIcons.chevronRight,
            size: Space.screen,
            color: colors.inkSecondary,
          ),
          onTap: onTap,
        ),
      ],
    );
  }
}

/// Opens the bottom sheet listing open [PaymentQuestion]s one by one.
/// When [focusQuestionId] is given, that question is shown first.
Future<void> showPaymentQuestionsSheet(
  BuildContext context, {
  String? focusQuestionId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PaymentQuestionsSheet(focusQuestionId: focusQuestionId),
  );
}

class _PaymentQuestionsSheet extends ConsumerStatefulWidget {
  const _PaymentQuestionsSheet({this.focusQuestionId});

  final String? focusQuestionId;

  @override
  ConsumerState<_PaymentQuestionsSheet> createState() =>
      _PaymentQuestionsSheetState();
}

class _PaymentQuestionsSheetState
    extends ConsumerState<_PaymentQuestionsSheet> {
  String? _answeringId;
  String? _error;

  Future<void> _answer(String questionId, String choiceId) async {
    if (_answeringId != null) return;
    setState(() {
      _answeringId = questionId;
      _error = null;
    });
    try {
      await ref
          .read(clutchRepositoryProvider)
          .answerPaymentQuestion(questionId, choiceId);
      if (!mounted) return;
      setState(() => _answeringId = null);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _answeringId = null;
        _error = 'Could not save your answer. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final questionsAsync = ref.watch(paymentQuestionsProvider);
    final colors = context.colors;
    final type = context.type;

    final raw = questionsAsync.value ?? const <PaymentQuestion>[];
    final ordered = <PaymentQuestion>[
      if (widget.focusQuestionId != null)
        ...raw.where((q) => q.id == widget.focusQuestionId),
      ...raw.where((q) => q.id != widget.focusQuestionId),
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ordered.isEmpty
                        ? 'Check these payments'
                        : 'Check these payments (${ordered.length})',
                    style: type.title,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.xs),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            if (questionsAsync.isLoading && ordered.isEmpty) ...[
              const SizedBox(height: Space.lg),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: Space.lg),
            ] else if (ordered.isEmpty) ...[
              const SizedBox(height: Space.md),
              Text('All caught up.', style: type.bodyStrong),
              const SizedBox(height: Space.xs),
              Text('No doubtful payments left to check.', style: type.caption),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ] else ...[
              const SizedBox(height: Space.tight),
              for (var i = 0; i < ordered.length; i++) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.item),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ordered[i].text, style: type.bodyStrong),
                      const SizedBox(height: Space.tight),
                      Wrap(
                        spacing: Space.tight,
                        runSpacing: Space.tight,
                        children: [
                          for (final choice in ordered[i].choices)
                            ActionChip(
                              label: Text(choice.label),
                              onPressed: _answeringId != null
                                  ? null
                                  : () => _answer(ordered[i].id, choice.id),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
