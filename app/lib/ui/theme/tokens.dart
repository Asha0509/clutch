// Design tokens, transcribed from design/tokens.json. This file and the rest
// of lib/ui/theme are the only places in lib/ui allowed to hold colour or size
// literals. If tokens.json changes, change it here too.
import 'package:material_ui/material_ui.dart';

/// Colour roles. Read them with `context.colors`.
@immutable
class ClutchColors extends ThemeExtension<ClutchColors> {
  const ClutchColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.hairline,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.primary,
    required this.onPrimary,
    required this.brandOrange,
    required this.onBrandOrange,
    required this.brandTeal,
    required this.positive,
    required this.positiveBg,
    required this.negative,
    required this.negativeBg,
    required this.warning,
    required this.warningBg,
    required this.focus,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color hairline;

  /// Body text. 13.9:1 on background (light).
  final Color ink;

  /// Captions and secondary lines. 7.4:1 on background (light).
  final Color inkSecondary;

  /// Placeholders and disabled text only. 4.4:1 on the paper background, so
  /// never use it for body or caption copy there.
  final Color inkTertiary;

  final Color primary;
  final Color onPrimary;
  final Color brandOrange;
  final Color onBrandOrange;

  /// The logo dot. Decorative, never text.
  final Color brandTeal;

  final Color positive;
  final Color positiveBg;
  final Color negative;
  final Color negativeBg;
  final Color warning;
  final Color warningBg;
  final Color focus;

  static const light = ClutchColors(
    background: Color(0xFFF8F7F3),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1EFE8),
    hairline: Color(0xFFE4E1D8),
    ink: Color(0xFF0F1A33),
    inkSecondary: Color(0xFF4A5468),
    inkTertiary: Color(0xFF6B7385),
    primary: Color(0xFF15213D),
    onPrimary: Color(0xFFFFFFFF),
    brandOrange: Color(0xFFF2A33A),
    onBrandOrange: Color(0xFF15213D),
    brandTeal: Color(0xFF2EC4B6),
    positive: Color(0xFF0B7A55),
    positiveBg: Color(0xFFE7F4EE),
    negative: Color(0xFFB42318),
    negativeBg: Color(0xFFFDECEA),
    warning: Color(0xFF8A4F05),
    warningBg: Color(0xFFFDF3E1),
    focus: Color(0xFF2F5BD3),
  );

  static const dark = ClutchColors(
    background: Color(0xFF0B1220),
    surface: Color(0xFF121A2B),
    surfaceMuted: Color(0xFF18223A),
    hairline: Color(0xFF24304A),
    ink: Color(0xFFEEF0F4),
    inkSecondary: Color(0xFFA9B1C2),
    inkTertiary: Color(0xFF8790A3),
    primary: Color(0xFFF2A33A),
    onPrimary: Color(0xFF15213D),
    brandOrange: Color(0xFFF2A33A),
    onBrandOrange: Color(0xFF15213D),
    brandTeal: Color(0xFF2EC4B6),
    positive: Color(0xFF4CC79A),
    positiveBg: Color(0xFF0F2A22),
    negative: Color(0xFFF2766B),
    negativeBg: Color(0xFF33171A),
    warning: Color(0xFFF2C06B),
    warningBg: Color(0xFF2E2412),
    focus: Color(0xFF8FB0FF),
  );

  @override
  ClutchColors copyWith() => this;

  @override
  ClutchColors lerp(ClutchColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ClutchColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      hairline: l(hairline, other.hairline),
      ink: l(ink, other.ink),
      inkSecondary: l(inkSecondary, other.inkSecondary),
      inkTertiary: l(inkTertiary, other.inkTertiary),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      brandOrange: l(brandOrange, other.brandOrange),
      onBrandOrange: l(onBrandOrange, other.onBrandOrange),
      brandTeal: l(brandTeal, other.brandTeal),
      positive: l(positive, other.positive),
      positiveBg: l(positiveBg, other.positiveBg),
      negative: l(negative, other.negative),
      negativeBg: l(negativeBg, other.negativeBg),
      warning: l(warning, other.warning),
      warningBg: l(warningBg, other.warningBg),
      focus: l(focus, other.focus),
    );
  }
}

/// The 4px bar beside a bank name, until we have licensed logos.
/// Approximate brand colours (tokens.json → bankAccents).
abstract final class BankAccents {
  static const _byBank = <String, Color>{
    'HDFC': Color(0xFF004C8F),
    'SBI': Color(0xFF1A4DA1),
    'ICICI': Color(0xFFAE282E),
    'Axis': Color(0xFF97144D),
    'Kotak': Color(0xFFED1C24),
    'IDFC FIRST': Color(0xFF9C1D26),
    'AU': Color(0xFF5C2D91),
    'Amex': Color(0xFF2E77BB),
  };
  static const other = Color(0xFF6B7385);

  static Color of(String? bank) => _byBank[bank] ?? other;
}

/// 8-pt grid.
abstract final class Space {
  static const double hairline = 1;
  static const double xxs = 2;
  static const double xs = 4;
  static const double tight = 8;
  static const double item = 12;
  static const double md = 16;
  static const double screen = 20;
  static const double lg = 24;
  static const double section = 28;
  static const double xl = 32;
  static const double touch = 48;
  static const double button = 52;
  static const double accentBar = 4;
}

abstract final class Radii {
  static const double xs = 6;
  static const double control = 12;
  static const double surface = 16;
  static const double sheet = 24;
  static const double full = 999;
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 250);
  static const countUp = Duration(milliseconds: 600);

  /// Material 3 standard easing. No bounce, no overshoot.
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// The suggestion card rises this far as it fades in.
  static const double rise = 8;
}

/// Readable widths.
abstract final class Widths {
  /// Body copy inside cards stays under ~40 characters per line.
  static const double readable = 340;
}
