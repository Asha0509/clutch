import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// Formats integer rupee digits using the contract's Indian grouping
/// (`24999` → `24,999`, `124999` → `1,24,999`).
class IndianRupeeInputFormatter extends TextInputFormatter {
  const IndianRupeeInputFormatter({this.maxDigits = 8});

  /// Up to ₹9,99,99,999.
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > maxDigits) {
      digits = digits.substring(0, maxDigits);
    }
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;
    if (parsed == 0) {
      return const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
    }
    final formatted = formatRupees(rupees(parsed)).replaceFirst('₹', '');
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Large tabular ₹ amount input with Indian grouping and numeric keypad
/// (DESIGN.md §8).
///
/// Emits integer paise via [onChangedPaise]; never uses `double` for money.
class AmountField extends StatefulWidget {
  const AmountField({
    super.key,
    required this.initialPaise,
    required this.onChangedPaise,
    this.label = 'Amount',
    this.hintText = '0',
    this.errorText,
    this.autofocus = false,
    this.enabled = true,
    this.focusNode,
  });

  final int initialPaise;
  final ValueChanged<int> onChangedPaise;
  final String label;
  final String hintText;
  final String? errorText;
  final bool autofocus;
  final bool enabled;
  final FocusNode? focusNode;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatInitial(widget.initialPaise),
    );
  }

  @override
  void didUpdateWidget(covariant AmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPaise != widget.initialPaise) {
      final currentPaise = _parsePaise(_controller.text);
      if (currentPaise != widget.initialPaise) {
        final next = _formatInitial(widget.initialPaise);
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    }
  }

  String _formatInitial(int paise) {
    if (paise <= 0) return '';
    return formatRupees(paise).replaceFirst('₹', '');
  }

  int _parsePaise(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    final parsed = int.tryParse(digits) ?? 0;
    return rupees(parsed);
  }

  void _handleChanged(String value) {
    widget.onChangedPaise(_parsePaise(value));
    setState(() {});
  }

  void _clear() {
    _controller.clear();
    widget.onChangedPaise(0);
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: type.caption),
        const SizedBox(height: Space.tight),
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: const [IndianRupeeInputFormatter()],
          onChanged: _handleChanged,
          style: type.hero,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: type.hero.copyWith(color: colors.inkTertiary),
            errorText: widget.errorText,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: Space.md, right: Space.xs),
              child: Text(
                '₹',
                style: type.hero.copyWith(color: colors.inkSecondary),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            suffixIcon: _controller.text.isEmpty || !widget.enabled
                ? null
                : IconButton(
                    onPressed: _clear,
                    tooltip: 'Clear amount',
                    icon: const Icon(ClutchIcons.close),
                  ),
          ),
        ),
      ],
    );
  }
}
