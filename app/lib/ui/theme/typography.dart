import 'package:material_ui/material_ui.dart';

/// The seven type roles from DESIGN.md §4. Read them with `context.type`.
///
/// Poppins is only for [hero] and [title]. Everything else is Inter.
/// All roles ask for tabular figures so amounts line up. (Poppins has no
/// `tnum` feature, so hero and title numbers stay proportional; they are
/// single figures, never columns.)
@immutable
class ClutchType extends ThemeExtension<ClutchType> {
  const ClutchType({
    required this.hero,
    required this.title,
    required this.section,
    required this.body,
    required this.bodyStrong,
    required this.caption,
    required this.micro,
  });

  /// 34/40 Poppins 600. The ONE number on a screen.
  final TextStyle hero;

  /// 22/28 Poppins 600. Screen and sheet titles.
  final TextStyle title;

  /// 15/20 Inter 600. Section labels and text actions.
  final TextStyle section;

  /// 15/22 Inter 400. Everything else.
  final TextStyle body;

  /// 15/22 Inter 500. Card names, merchant names.
  final TextStyle bodyStrong;

  /// 13/18 Inter 400. Secondary lines, timestamps.
  final TextStyle caption;

  /// 12/16 Inter 500. Badges, chart labels. Never smaller.
  final TextStyle micro;

  static const display = 'Poppins';
  static const text = 'Inter';
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle _style(
    String family,
    double size,
    double line,
    FontWeight weight,
    Color color,
  ) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    color: color,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
    fontFeatures: tabular,
  );

  factory ClutchType.withColors({
    required Color ink,
    required Color inkSecondary,
  }) => ClutchType(
    hero: _style(display, 34, 40, FontWeight.w600, ink),
    title: _style(display, 22, 28, FontWeight.w600, ink),
    section: _style(text, 15, 20, FontWeight.w600, ink),
    body: _style(text, 15, 22, FontWeight.w400, ink),
    bodyStrong: _style(text, 15, 22, FontWeight.w500, ink),
    caption: _style(text, 13, 18, FontWeight.w400, inkSecondary),
    micro: _style(text, 12, 16, FontWeight.w500, inkSecondary),
  );

  @override
  ClutchType copyWith() => this;

  @override
  ClutchType lerp(ClutchType? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return ClutchType(
      hero: l(hero, other.hero),
      title: l(title, other.title),
      section: l(section, other.section),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      caption: l(caption, other.caption),
      micro: l(micro, other.micro),
    );
  }

  /// Maps our roles onto Material's text theme, so stock components pick them
  /// up. Material's extra slots reuse the nearest role; there are no new sizes.
  TextTheme toTextTheme() => TextTheme(
    displayLarge: hero,
    displayMedium: hero,
    displaySmall: hero,
    headlineLarge: hero,
    headlineMedium: title,
    headlineSmall: title,
    titleLarge: title,
    titleMedium: section,
    titleSmall: bodyStrong,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: section,
    labelMedium: micro,
    labelSmall: micro,
  );
}
