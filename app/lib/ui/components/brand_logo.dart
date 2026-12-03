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
/// `logo_reversed` in dark mode) with a safe typographic fallback if assets
/// haven't been registered in `pubspec.yaml` yet.
class ClutchBrandWordmark extends StatelessWidget {
  const ClutchBrandWordmark({super.key, this.height = 36});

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
/// clean fallback for Settings → About and Onboarding.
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

/// Short brand hand-off screen shown after the system splash:
/// - [isFirstLaunch]: stays ~1.2 s leading into onboarding frame 1.
/// - Every other launch: fast cross-fade (≤ 400 ms) with no added delay.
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
  late final Animation<double> _opacity;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    final totalMs = widget.isFirstLaunch ? 1520 : 320;
    final fadeStart = widget.isFirstLaunch ? 1200 / totalMs : 0.0;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _opacity = Tween<double>(begin: 1, end: 0).animate(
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
            opacity: _opacity,
            child: ColoredBox(
              // Matches Android system splash brand navy (#15213D).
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
                        Image.asset(
                          BrandAssets.reversed,
                          height: 48,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Text(
                            'clutch.',
                            style: context.type.title.copyWith(
                              color: ClutchColors.light.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.item),
                        Text(
                          'Your cards owe you money. We collect.',
                          style: context.type.caption.copyWith(
                            color: ClutchColors.light.onPrimary.withValues(
                              alpha: 0.82,
                            ),
                          ),
                          textAlign: TextAlign.center,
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
