import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// Brand asset paths under `app/assets/brand/`.
abstract final class BrandAssets {
  static const mark = 'assets/brand/logo_mark.png';
  static const horizontal = 'assets/brand/logo_horizontal.png';
  static const reversed = 'assets/brand/logo_reversed.png';
  static const tagline = 'assets/brand/logo_tagline.png';
}

/// Renders the Clutch wordmark (`logo_horizontal` in light mode,
/// `logo_reversed` in dark mode) with a safe typographic fallback.
class ClutchBrandWordmark extends StatelessWidget {
  const ClutchBrandWordmark({super.key, this.height = 32});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asset = isDark ? BrandAssets.reversed : BrandAssets.horizontal;
    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Clutch',
      errorBuilder: (_, _, _) => Text('clutch.', style: context.type.title),
    );
  }
}

/// Renders `logo_tagline` ("Your cards owe you money. We collect.") with a
/// clean fallback for Settings → About.
class ClutchBrandTagline extends StatelessWidget {
  const ClutchBrandTagline({super.key, this.height = 56});

  final double height;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Image.asset(
      BrandAssets.tagline,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Clutch — Your cards owe you money. We collect.',
      errorBuilder: (_, _, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('clutch.', style: type.title),
          const SizedBox(height: Space.xxs),
          Text('Your cards owe you money. We collect.', style: type.caption),
        ],
      ),
    );
  }
}

/// Brand launch overlay shown on every app open directly after Android's
/// native splash: brand navy `#15213D`, `logo_reversed`, and the tagline
/// **"Your cards owe you money. We collect."** with a crisp, subtle settle
/// and cross-fade into the app.
class BrandSplashOverlay extends StatefulWidget {
  const BrandSplashOverlay({
    super.key,
    required this.child,
    this.isFirstLaunch = false,
  });

  final Widget child;
  final bool isFirstLaunch;

  @override
  State<BrandSplashOverlay> createState() => _BrandSplashOverlayState();
}

class _BrandSplashOverlayState extends State<BrandSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _overlayOpacity;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _logoScale;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    // Fast on every open (~950 ms total including fade) so counter use stays
    // snappy, slightly longer (~1.45 s) on first launch.
    final totalMs = widget.isFirstLaunch ? 1450 : 950;
    final fadeStart = widget.isFirstLaunch ? 0.72 : 0.66;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic),
      ),
    );
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.42, curve: Curves.easeOut),
      ),
    );
    _overlayOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(fadeStart, 1.0, curve: Curves.easeOut),
      ),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _removed = true);
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_removed) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: FadeTransition(
            opacity: _overlayOpacity,
            child: Material(
              // Matches Android native splash brand navy (#15213D) and provides
              // a Material ancestor so Text never falls back to yellow double
              // underlines above the Navigator.
              color: ClutchColors.light.primary,
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: _logoScale,
                          child: Image.asset(
                            BrandAssets.reversed,
                            height: 52,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Text(
                              'clutch.',
                              style: context.type.hero.copyWith(
                                color: ClutchColors.light.onPrimary,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        FadeTransition(
                          opacity: _taglineOpacity,
                          child: Text(
                            'Your cards owe you money. We collect.',
                            style: context.type.section.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.94,
                              ),
                              decoration: TextDecoration.none,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
