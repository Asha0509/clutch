import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../theme/clutch_theme.dart';

/// Opens the "Update spent so far" modal bottom sheet for a card whose
/// [periods] list is non-empty. Returns `true` if any period was saved or
/// cleared.
Future<bool> showSpentSoFarSheet(
  BuildContext context, {
  required String cardId,
  required String cardLabel,
  required List<SpendPeriod> periods,
  required Future<void> Function(
    String cardId,
    MilestonePeriod period,
    int? amountPaise,
  )
  onSavePeriod,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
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
                  child: Text('Update spent so far', style: context.type.title),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(false),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(cardLabel, style: context.type.caption),
            const SizedBox(height: Space.md),
            SpentSoFarForm(
              cardId: cardId,
              periods: periods,
              onSavePeriod: onSavePeriod,
              onDone: (changed) => Navigator.of(context).pop(changed),
              showSkip: false,
            ),
          ],
        ),
      ),
    ),
  );
  return saved ?? false;
}

/// Reusable "Spent so far" form (one whole-rupee field per [SpendPeriod]).
///
/// Rules:
/// - Prefills with `spentPaise` only when `spentPaise > 0`.
/// - Empty field means skip; does not save 0 unless the user types `0`.
/// - Saves only fields the user changed (saving resets the "as of" timestamp).
/// - Clearing a previously entered field saves `null`.
class SpentSoFarForm extends StatefulWidget {
  const SpentSoFarForm({
    super.key,
    required this.cardId,
    required this.periods,
    required this.onSavePeriod,
    required this.onDone,
    this.showSkip = true,
  });

  final String cardId;
  final List<SpendPeriod> periods;
  final Future<void> Function(
    String cardId,
    MilestonePeriod period,
    int? amountPaise,
  )
  onSavePeriod;
  final ValueChanged<bool> onDone;
  final bool showSkip;

  @override
  State<SpentSoFarForm> createState() => _SpentSoFarFormState();
}

class _SpentSoFarFormState extends State<SpentSoFarForm> {
  late final Map<MilestonePeriod, TextEditingController> _controllers;
  late final Map<MilestonePeriod, String> _initialTexts;
  final Set<MilestonePeriod> _cleared = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllers = {};
    _initialTexts = {};
    for (final p in widget.periods) {
      final initial = p.spentPaise > 0 ? '${p.spentPaise ~/ 100}' : '';
      _initialTexts[p.period] = initial;
      _controllers[p.period] = TextEditingController(text: initial);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    // Validate all changed fields before saving any.
    final pendingWrites = <(MilestonePeriod, int?)>[];
    for (final p in widget.periods) {
      final current = _controllers[p.period]!.text.trim();
      final initial = _initialTexts[p.period]!;
      final explicitlyCleared = _cleared.contains(p.period);

      if (current == initial && !explicitlyCleared) {
        continue;
      }
      if (current.isEmpty) {
        // Clearing an existing figure returns to Clutch's own total.
        if (initial.isNotEmpty || p.enteredOn != null || explicitlyCleared) {
          pendingWrites.add((p.period, null));
        }
        continue;
      }
      final wholeRupees = int.tryParse(current);
      if (wholeRupees == null || wholeRupees < 0) {
        setState(() => _error = 'Enter whole rupees (numbers only).');
        return;
      }
      pendingWrites.add((p.period, rupees(wholeRupees)));
    }

    if (pendingWrites.isEmpty) {
      widget.onDone(false);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      for (final (period, amountPaise) in pendingWrites) {
        await widget.onSavePeriod(widget.cardId, period, amountPaise);
      }
      if (!mounted) return;
      setState(() => _saving = false);
      widget.onDone(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save spent so far. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Check your bank app or statements. Leave out rent, fuel and wallet loads if your bank doesn't count them.",
          style: type.caption,
        ),
        const SizedBox(height: Space.md),
        for (var i = 0; i < widget.periods.length; i++) ...[
          if (i > 0) const SizedBox(height: Space.lg),
          _PeriodField(
            period: widget.periods[i],
            controller: _controllers[widget.periods[i].period]!,
            cleared: _cleared.contains(widget.periods[i].period),
            onChanged: () {
              if (_cleared.remove(widget.periods[i].period) || _error != null) {
                setState(() => _error = null);
              }
            },
            onClear: () {
              _controllers[widget.periods[i].period]!.clear();
              setState(() {
                _cleared.add(widget.periods[i].period);
                _error = null;
              });
            },
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: Space.tight),
          Text(_error!, style: type.caption.copyWith(color: colors.negative)),
        ],
        const SizedBox(height: Space.lg),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? SizedBox(
                    width: Space.screen,
                    height: Space.screen,
                    child: CircularProgressIndicator(
                      strokeWidth: Space.xxs,
                      color: colors.onPrimary,
                    ),
                  )
                : const Text('Save'),
          ),
        ),
        if (widget.showSkip) ...[
          const SizedBox(height: Space.tight),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _saving ? null : () => widget.onDone(false),
              child: const Text('Skip'),
            ),
          ),
        ],
      ],
    );
  }
}

class _PeriodField extends StatelessWidget {
  const _PeriodField({
    required this.period,
    required this.controller,
    required this.cleared,
    required this.onChanged,
    required this.onClear,
  });

  final SpendPeriod period;
  final TextEditingController controller;
  final bool cleared;
  final VoidCallback onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: 'Spent on this card since ${shortDate(period.startsOn)}',
            prefixText: '₹ ',
            hintText: period.spentPaise > 0
                ? formatRupees(period.spentPaise)
                : '0',
          ),
        ),
        if (period.unlocks.isNotEmpty) ...[
          const SizedBox(height: Space.xs),
          Text(
            'Counts towards: ${period.unlocks.join(' · ')}',
            style: type.caption,
          ),
        ],
        if (period.enteredOn != null && !cleared) ...[
          const SizedBox(height: Space.xxs),
          Row(
            children: [
              Expanded(
                child: Text(
                  'You entered this on ${shortDate(period.enteredOn!)}. Payments since then are added.',
                  style: type.caption.copyWith(color: colors.inkSecondary),
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
