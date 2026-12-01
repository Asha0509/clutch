import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

export 'icons.dart';
export 'tokens.dart';
export 'typography.dart';

/// Light and dark [ThemeData], built only from tokens.
abstract final class ClutchTheme {
  static ThemeData get light => _build(Brightness.light, ClutchColors.light);
  static ThemeData get dark => _build(Brightness.dark, ClutchColors.dark);

  static ThemeData _build(Brightness brightness, ClutchColors c) {
    final type = ClutchType.withColors(
      ink: c.ink,
      inkSecondary: c.inkSecondary,
    );
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.surfaceMuted,
      onPrimaryContainer: c.ink,
      secondary: c.ink,
      onSecondary: c.background,
      secondaryContainer: c.surfaceMuted,
      onSecondaryContainer: c.ink,
      tertiary: c.positive,
      onTertiary: c.surface,
      error: c.negative,
      onError: c.surface,
      errorContainer: c.negativeBg,
      onErrorContainer: c.negative,
      // The page is warm paper; raised surfaces use surfaceContainerLowest.
      surface: c.background,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSecondary,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceMuted,
      surfaceContainerHighest: c.surfaceMuted,
      surfaceTint: Colors.transparent,
      outline: c.inkTertiary,
      outlineVariant: c.hairline,
      shadow: c.ink,
      scrim: c.ink,
      inverseSurface: c.ink,
      onInverseSurface: c.background,
      inversePrimary: c.brandOrange,
    );
    final textTheme = type.toTextTheme();
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.control),
    );
    final hairlineSide = BorderSide(color: c.hairline, width: Space.hairline);

    WidgetStateProperty<Color?> overlay(Color base) =>
        WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return base.withValues(alpha: 0.10);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return base.withValues(alpha: 0.06);
          }
          return null;
        });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.hairline,
      splashFactory: InkRipple.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      fontFamily: ClutchType.text,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [c, type],
      iconTheme: IconThemeData(color: c.ink, size: 24),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.focus.withValues(alpha: 0.24),
        selectionHandleColor: c.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: Space.screen,
        toolbarHeight: 64,
        titleTextStyle: type.title,
        iconTheme: IconThemeData(color: c.ink, size: 24),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Space.touch, Space.button),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: Space.lg),
          ),
          shape: WidgetStatePropertyAll(controlShape),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: WidgetStatePropertyAll(type.section),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.disabled) ? c.surfaceMuted : c.primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.disabled) ? c.inkTertiary : c.onPrimary,
          ),
          overlayColor: overlay(c.onPrimary),
        ),
      ),
      // Elevated buttons are not part of our language; make them look filled.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          elevation: 0,
          minimumSize: const Size(Space.touch, Space.button),
          shape: controlShape,
          textStyle: type.section,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Space.touch, Space.button),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: Space.lg),
          ),
          shape: WidgetStatePropertyAll(controlShape),
          side: WidgetStatePropertyAll(hairlineSide),
          textStyle: WidgetStatePropertyAll(type.section),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.inkTertiary : c.ink,
          ),
          overlayColor: overlay(c.ink),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Space.touch, Space.touch),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: Space.item),
          ),
          shape: WidgetStatePropertyAll(controlShape),
          textStyle: WidgetStatePropertyAll(type.section),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.inkTertiary : c.ink,
          ),
          overlayColor: overlay(c.ink),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Space.touch, Space.touch),
          ),
          foregroundColor: WidgetStatePropertyAll(c.ink),
          overlayColor: overlay(c.ink),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: c.surfaceMuted,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.full),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => type.micro.copyWith(
            color: s.contains(WidgetState.selected) ? c.ink : c.inkSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? c.ink : c.inkSecondary,
          ),
        ),
        overlayColor: overlay(c.ink),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 1,
        shadowColor: ClutchColors.light.ink.withValues(alpha: 0.14),
        modalBarrierColor: ClutchColors.dark.background.withValues(
          alpha: brightness == Brightness.dark ? 0.64 : 0.36,
        ),
        showDragHandle: true,
        dragHandleColor: c.hairline,
        dragHandleSize: const Size(32, Space.xs),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.screen),
        minVerticalPadding: Space.item,
        minTileHeight: 56,
        horizontalTitleGap: Space.item,
        iconColor: c.ink,
        textColor: c.ink,
        titleTextStyle: type.bodyStrong,
        subtitleTextStyle: type.caption,
        leadingAndTrailingTextStyle: type.body,
        tileColor: Colors.transparent,
        selectedColor: c.ink,
        selectedTileColor: c.surfaceMuted,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.md,
        ),
        hintStyle: type.body.copyWith(color: c.inkTertiary),
        labelStyle: type.body.copyWith(color: c.inkSecondary),
        floatingLabelStyle: type.caption,
        helperStyle: type.caption,
        errorStyle: type.caption.copyWith(color: c.negative),
        prefixIconColor: c.inkSecondary,
        suffixIconColor: c.inkSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: hairlineSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: hairlineSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: c.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: c.negative),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: c.negative, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: hairlineSide,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.hairline,
        thickness: Space.hairline,
        space: Space.hairline,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.surface),
          side: hairlineSide,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sheet),
        ),
        titleTextStyle: type.title,
        contentTextStyle: type.body,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: type.body.copyWith(color: c.background),
        actionTextColor: c.background,
        behavior: SnackBarBehavior.floating,
        elevation: 1,
        shape: controlShape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.ink,
        linearTrackColor: c.hairline,
        circularTrackColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(Radii.control / 2),
        ),
        textStyle: type.caption.copyWith(color: c.background),
      ),
    );
  }
}

/// Short accessors so widgets read tokens, never literals.
extension ClutchThemeContext on BuildContext {
  ClutchColors get colors => Theme.of(this).extension<ClutchColors>()!;
  ClutchType get type => Theme.of(this).extension<ClutchType>()!;
}
