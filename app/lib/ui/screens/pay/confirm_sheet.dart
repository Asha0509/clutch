import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../theme/clutch_theme.dart';

/// Opens [ConfirmSheet] as a Material 3 modal bottom sheet.
/// Returns the confirmed [PayOption] if the user confirmed, or null if dismissed.
Future<PayOption?> showConfirmSheet(
  BuildContext context, {
  required Purchase purchase,
  required Recommendation recommendation,
  required Future<void> Function(PayOption selected) onConfirm,
  Future<void> Function(SuggestionProblem? problem)? onRate,
  PayOption? initialSelection,
}) {
  return showModalBottomSheet<PayOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ConfirmSheet(
      purchase: purchase,
      recommendation: recommendation,
      onConfirm: onConfirm,
      onRate: onRate,
      initialSelection: initialSelection,
    ),
  );
}

/// Confirms which payment method the user actually used.
///
/// On confirmation: triggers a haptic tick and counts up the saved amount once
/// over 600ms (DESIGN.md §7).
class ConfirmSheet extends StatefulWidget {
  const ConfirmSheet({
    super.key,
    required this.purchase,
    required this.recommendation,
    required this.onConfirm,
    this.onRate,
    this.initialSelection,
  });

  final Purchase purchase;
  final Recommendation recommendation;
  final Future<void> Function(PayOption selected) onConfirm;
  final Future<void> Function(SuggestionProblem? problem)? onRate;
  final PayOption? initialSelection;

  @override
  State<ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<ConfirmSheet>
    with SingleTickerProviderStateMixin {
  late PayOption _selected;
  bool _submitting = false;
  bool _confirmed = false;
  String? _error;

  late final AnimationController _countController = AnimationController(
    vsync: this,
    duration: Motion.countUp,
  );
  late final Animation<double> _countCurve = CurvedAnimation(
    parent: _countController,
    curve: Motion.standard,
  );

  List<PayOption> get _allOptions => [
    widget.recommendation.best,
    ...widget.recommendation.others,
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelection ?? widget.recommendation.best;
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onConfirm(_selected);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() {
        _submitting = false;
        _confirmed = true;
      });
      _countController.forward(from: 0);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Could not record this payment. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: _confirmed
            ? _ConfirmedBody(
                purchase: widget.purchase,
                selected: _selected,
                animation: _countCurve,
                onRate: widget.onRate,
                onDone: () => Navigator.of(context).pop(_selected),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      Space.xs,
                      Space.tight,
                      Space.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Confirm payment', style: type.title),
                        ),
                        IconButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).maybePop(),
                          tooltip: 'Close',
                          icon: const Icon(ClutchIcons.close),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.purchase.merchant.name,
                            style: type.bodyStrong,
                          ),
                        ),
                        const SizedBox(width: Space.md),
                        Money(
                          widget.purchase.amountPaise,
                          role: MoneyRole.bodyStrong,
                          tone: MoneyTone.neutral,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Text('Paid with', style: type.caption),
                  ),
                  const SizedBox(height: Space.tight),
                  const Divider(),
                  for (final option in _allOptions) ...[
                    MethodRow(
                      option: option,
                      selected: option.methodId == _selected.methodId,
                      onTap: _submitting
                          ? null
                          : () => setState(() => _selected = option),
                    ),
                    const Divider(),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: Space.item),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                      ),
                      child: Text(
                        _error!,
                        style: type.caption.copyWith(color: colors.negative),
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.md),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? SizedBox(
                                width: Space.screen,
                                height: Space.screen,
                                child: CircularProgressIndicator(
                                  strokeWidth: Space.xxs,
                                  color: colors.onPrimary,
                                ),
                              )
                            : Text('Paid with ${_selected.label}'),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ConfirmedBody extends StatelessWidget {
  const _ConfirmedBody({
    required this.purchase,
    required this.selected,
    required this.animation,
    required this.onDone,
    this.onRate,
  });

  final Purchase purchase;
  final PayOption selected;
  final Animation<double> animation;
  final VoidCallback onDone;
  final Future<void> Function(SuggestionProblem? problem)? onRate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final targetPaise = selected.savedVsDefaultPaise > 0
        ? selected.savedVsDefaultPaise
        : selected.valuePaise;
    final heading = selected.savedVsDefaultPaise > 0
        ? 'Est. saved on this payment'
        : 'Earned on this payment';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.xs,
        Space.screen,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                ClutchIcons.checkCircle,
                size: Space.lg,
                color: colors.positive,
              ),
              const SizedBox(width: Space.tight),
              Expanded(child: Text('Payment recorded', style: type.title)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Text(heading, style: type.caption),
          const SizedBox(height: Space.xxs),
          AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final displayed = (targetPaise * animation.value).round();
              return Text(
                formatRupees(displayed),
                style: type.hero.copyWith(
                  color: targetPaise > 0 ? colors.positive : colors.ink,
                ),
              );
            },
          ),
          const SizedBox(height: Space.item),
          Text(
            '${formatRupees(purchase.amountPaise)} at ${purchase.merchant.name} · ${selected.label}',
            style: type.body.copyWith(color: colors.inkSecondary),
          ),
          if (!purchase.merchant.isPerson && onRate != null) ...[
            const SizedBox(height: Space.md),
            SuggestionRatingCard(onRate: onRate!),
          ],
          const SizedBox(height: Space.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: onDone, child: const Text('Done')),
          ),
        ],
      ),
    );
  }
}
