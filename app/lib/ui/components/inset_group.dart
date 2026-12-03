import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';

/// Clean inset grouped surface (`16px` radius, `colors.surface`, hairline border)
/// that replaces raw edge-to-edge settings dividers with a tactile, scannable
/// Fold/Copilot-style container while keeping zero nested cards-in-cards.
class InsetGroup extends StatelessWidget {
  const InsetGroup({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.surface),
          side: BorderSide(color: colors.hairline, width: Space.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(indent: Space.md, endIndent: Space.md),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
