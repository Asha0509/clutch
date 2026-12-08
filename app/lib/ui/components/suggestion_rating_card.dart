import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// One-or-two-tap feedback card shown after a non-person payment is recorded:
/// "Was this suggestion right?" -> Yes / No -> four structured choices -> "Thanks".
///
/// No free-text input (privacy), one answer per payment, always optional.
class SuggestionRatingCard extends StatefulWidget {
  const SuggestionRatingCard({super.key, required this.onRate});

  /// Called once with `null` for Yes or a [SuggestionProblem] for No.
  final Future<void> Function(SuggestionProblem? problem) onRate;

  @override
  State<SuggestionRatingCard> createState() => _SuggestionRatingCardState();
}

class _SuggestionRatingCardState extends State<SuggestionRatingCard> {
  static const _choices = <(String, SuggestionProblem)>[
    ("The discount didn't apply", SuggestionProblem.discountMissing),
    ('Rewards or fees were different', SuggestionProblem.rewardsWrong),
    ("The card wasn't accepted", SuggestionProblem.cardNotAccepted),
    ('Something else', SuggestionProblem.other),
  ];

  bool _pickingProblem = false;
  bool _saving = false;
  bool _saved = false;

  Future<void> _submit(SuggestionProblem? problem) async {
    if (_saving || _saved) return;
    setState(() => _saving = true);
    try {
      await widget.onRate(problem);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: colors.hairline, width: Space.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_saved)
              Text('Thanks', style: type.bodyStrong)
            else if (!_pickingProblem) ...[
              Text('Was this suggestion right?', style: type.bodyStrong),
              const SizedBox(height: Space.tight),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => _submit(null),
                      child: const Text('Yes'),
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => setState(() => _pickingProblem = true),
                      child: const Text('No'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text('What was different?', style: type.bodyStrong),
              const SizedBox(height: Space.tight),
              for (final (label, problem) in _choices) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _submit(problem),
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    child: Text(label),
                  ),
                ),
                const SizedBox(height: Space.xs),
              ],
            ],
            const SizedBox(height: Space.xs),
            Text(
              'Stays on your phone unless you share your debug report.',
              style: type.caption,
            ),
          ],
        ),
      ),
    );
  }
}
