import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// Which type role a [Money] figure uses.
enum MoneyRole { hero, title, bodyStrong, body, caption }

/// What the colour of a [Money] figure means.
enum MoneyTone {
  /// Ink. Amounts being paid, balances.
  neutral,

  /// Secondary ink. Amounts in supporting lines.
  muted,

  /// Money saved or earned.
  positive,

  /// Fees, money lost, overdue.
  negative,

  /// Positive above zero, negative below, neutral at zero.
  bySign,
}

/// Paise → ₹ text, with sign and colour semantics. Formats only with
/// [formatRupees]; never computes.
///
/// Changes in value cross-fade (DESIGN.md §7).
class Money extends StatelessWidget {
  const Money(
    this.paise, {
    super.key,
    this.role = MoneyRole.body,
    this.tone = MoneyTone.neutral,
    this.signed = false,
    this.showPaise = false,
    this.suffix,
    this.textAlign = TextAlign.end,
  });

  final int paise;
  final MoneyRole role;
  final MoneyTone tone;

  /// Prefix "+" on positive amounts. Negative amounts always carry "−".
  final bool signed;
  final bool showPaise;

  /// Plain words after the amount, same style: "a year", "to go".
  final String? suffix;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final base = switch (role) {
      MoneyRole.hero => type.hero,
      MoneyRole.title => type.title,
      MoneyRole.bodyStrong => type.bodyStrong,
      MoneyRole.body => type.body,
      MoneyRole.caption => type.caption,
    };
    final color = switch (tone) {
      MoneyTone.neutral => colors.ink,
      MoneyTone.muted => colors.inkSecondary,
      MoneyTone.positive => colors.positive,
      MoneyTone.negative => colors.negative,
      MoneyTone.bySign =>
        paise > 0
            ? colors.positive
            : paise < 0
            ? colors.negative
            : colors.ink,
    };
    final amount = formatRupees(paise, signed: signed, showPaise: showPaise);
    final text = suffix == null ? amount : '$amount $suffix';

    return AnimatedSwitcher(
      duration: Motion.base,
      switchInCurve: Motion.standard,
      switchOutCurve: Motion.standard,
      layoutBuilder: (current, previous) => Stack(
        alignment: textAlign == TextAlign.start
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.centerEnd,
        children: [...previous, ?current],
      ),
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: textAlign,
        maxLines: 1,
        softWrap: false,
        style: base.copyWith(color: color),
      ),
    );
  }
}
