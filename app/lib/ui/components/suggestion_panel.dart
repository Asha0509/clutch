import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme/clutch_theme.dart';
import 'money.dart';

/// The primary recommendation card: best payment method, hero ₹ saved,
/// 2-line reason, "How we worked this out" link, and last-checked time.
///
/// This is the ONLY raised surface on the Pay screen (DESIGN.md §3, §8).
/// Fades in and rises 8px when it appears (DESIGN.md §7).
class SuggestionPanel extends StatefulWidget {
  const SuggestionPanel({
    super.key,
    required this.option,
    required this.checkedAt,
    required this.now,
    required this.onOpenWorking,
    this.isLoading = false,
  });

  final PayOption? option;
  final DateTime? checkedAt;
  final DateTime now;
  final VoidCallback? onOpenWorking;
  final bool isLoading;

  @override
  State<SuggestionPanel> createState() => _SuggestionPanelState();
}

class _SuggestionPanelState extends State<SuggestionPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.base,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Motion.standard,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, Motion.rise / 160),
    end: Offset.zero,
  ).animate(_opacity);

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant SuggestionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading && !widget.isLoading) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(Radii.surface),
            border: Border.all(color: colors.hairline, width: Space.hairline),
          ),
          child: widget.isLoading || widget.option == null
              ? const _SuggestionSkeleton()
              : _SuggestionBody(
                  option: widget.option!,
                  checkedAt: widget.checkedAt,
                  now: widget.now,
                  onOpenWorking: widget.onOpenWorking,
                ),
        ),
      ),
    );
  }
}

class _SuggestionBody extends StatelessWidget {
  const _SuggestionBody({
    required this.option,
    required this.checkedAt,
    required this.now,
    required this.onOpenWorking,
  });

  final PayOption option;
  final DateTime? checkedAt;
  final DateTime now;
  final VoidCallback? onOpenWorking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final stale = checkedAt != null && isStale(checkedAt!, now);

    final hasSavings = option.savedVsDefaultPaise > 0;
    final hasValue = option.valuePaise > 0;
    final heroPaise = hasSavings
        ? option.savedVsDefaultPaise
        : option.valuePaise;
    final heroLabel = hasSavings
        ? 'Saves about'
        : hasValue
        ? 'Earns'
        : 'Estimated return';
    final heroTone = heroPaise > 0 ? MoneyTone.positive : MoneyTone.neutral;

    return Padding(
      padding: const EdgeInsets.all(Space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: Space.accentBar,
                height: Space.screen,
                decoration: BoxDecoration(
                  color: BankAccents.of(option.bank),
                  borderRadius: BorderRadius.circular(Radii.full),
                ),
              ),
              const SizedBox(width: Space.item),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Use ${option.label}',
                    style: type.bodyStrong,
                    children: [
                      if (option.last4 != null && option.last4!.isNotEmpty)
                        TextSpan(
                          text: ' · ${option.last4}',
                          style: type.caption,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Semantics(
            button: onOpenWorking != null,
            label: '$heroLabel, tap to see how we worked this out',
            child: InkWell(
              onTap: onOpenWorking,
              borderRadius: BorderRadius.circular(Radii.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heroLabel, style: type.caption),
                    const SizedBox(height: Space.xxs),
                    Money(
                      heroPaise,
                      role: MoneyRole.hero,
                      tone: heroTone,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (option.reasonLines.isNotEmpty) ...[
            const SizedBox(height: Space.item),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Widths.readable),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var i = 0;
                    i < option.reasonLines.take(2).length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(height: Space.xs),
                    Text(
                      option.reasonLines[i],
                      style: type.body.copyWith(color: colors.inkSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          const Divider(),
          const SizedBox(height: Space.xxs),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onOpenWorking,
                  borderRadius: BorderRadius.circular(Radii.control),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.touch),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'How we worked this out',
                            style: type.section.copyWith(color: colors.ink),
                          ),
                        ),
                        const SizedBox(width: Space.xs),
                        Icon(
                          ClutchIcons.chevronRight,
                          size: Space.screen,
                          color: colors.inkSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (checkedAt != null) ...[
                const SizedBox(width: Space.tight),
                Text(
                  checkedAgo(checkedAt!, now),
                  style: type.caption.copyWith(
                    color: stale ? colors.warning : colors.inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SuggestionSkeleton extends StatelessWidget {
  const _SuggestionSkeleton();

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.surfaceMuted;

    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: muted,
          borderRadius: BorderRadius.circular(Radii.xs),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(Space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          bar(0.55, Space.screen),
          const SizedBox(height: Space.lg),
          bar(0.20, Space.item),
          const SizedBox(height: Space.tight),
          bar(0.45, Space.xl),
          const SizedBox(height: Space.md),
          bar(1.0, Space.md),
          const SizedBox(height: Space.tight),
          bar(0.72, Space.md),
          const SizedBox(height: Space.md),
          const Divider(),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(flex: 3, child: bar(0.85, Space.md)),
              const SizedBox(width: Space.md),
              Expanded(flex: 2, child: bar(0.75, Space.item)),
            ],
          ),
        ],
      ),
    );
  }
}
