import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme/clutch_theme.dart';
import 'money.dart';

/// Opens [WorkingSheet] as a Material 3 modal bottom sheet.
Future<void> showWorkingSheet(
  BuildContext context, {
  required PayOption option,
  required DateTime checkedAt,
  required DateTime now,
  required String catalogueVersion,
  List<Uri> sources = const [],
  String? merchantName,
  ValueChanged<Uri>? onOpenSource,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => WorkingSheet(
      option: option,
      checkedAt: checkedAt,
      now: now,
      catalogueVersion: catalogueVersion,
      sources: sources,
      merchantName: merchantName,
      onOpenSource: onOpenSource,
    ),
  );
}

/// Receipt-style breakdown of "How we worked this out": each calculation line +
/// ₹, total, freshness timestamp, catalogue version, and source links
/// (DESIGN.md §1, §8).
class WorkingSheet extends StatelessWidget {
  const WorkingSheet({
    super.key,
    required this.option,
    required this.checkedAt,
    required this.now,
    required this.catalogueVersion,
    this.sources = const [],
    this.merchantName,
    this.onOpenSource,
  });

  final PayOption option;
  final DateTime checkedAt;
  final DateTime now;
  final String catalogueVersion;
  final List<Uri> sources;
  final String? merchantName;
  final ValueChanged<Uri>? onOpenSource;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final stale = isStale(checkedAt, now);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('How we worked this out', style: type.title),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Row(
              children: [
                Container(
                  width: Space.accentBar,
                  height: Space.md,
                  decoration: BoxDecoration(
                    color: BankAccents.of(option.bank),
                    borderRadius: BorderRadius.circular(Radii.full),
                  ),
                ),
                const SizedBox(width: Space.tight),
                Expanded(
                  child: Text(
                    merchantName == null
                        ? option.label
                        : '${option.label} · $merchantName',
                    style: type.bodyStrong,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            if (option.working.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Text(
                  option.whyNot ??
                      (option.reasonLines.isNotEmpty
                          ? option.reasonLines.join(' ')
                          : 'No rewards or offers apply to this payment.'),
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
              )
            else
              for (final line in option.working) ...[
                _ReceiptRow(
                  label: line.label,
                  note: line.note,
                  amountPaise: line.amountPaise,
                ),
                const SizedBox(height: Space.item),
              ],
            const Divider(),
            const SizedBox(height: Space.item),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: Text('Total value', style: type.bodyStrong)),
                const SizedBox(width: Space.item),
                Money(
                  option.valuePaise,
                  role: MoneyRole.bodyStrong,
                  tone: MoneyTone.bySign,
                ),
              ],
            ),
            if (option.savedVsDefaultPaise != option.valuePaise) ...[
              const SizedBox(height: Space.tight),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text('Saved vs default card', style: type.caption),
                  ),
                  const SizedBox(width: Space.item),
                  Money(
                    option.savedVsDefaultPaise,
                    role: MoneyRole.body,
                    tone: MoneyTone.bySign,
                    signed: true,
                  ),
                ],
              ),
            ],
            const SizedBox(height: Space.lg),
            const Divider(),
            const SizedBox(height: Space.md),
            Text(
              '${checkedAgo(checkedAt, now)} · Rules $catalogueVersion',
              style: type.caption.copyWith(
                color: stale ? colors.warning : colors.inkSecondary,
              ),
            ),
            if (sources.isNotEmpty) ...[
              const SizedBox(height: Space.tight),
              for (final uri in sources)
                InkWell(
                  onTap: onOpenSource == null ? null : () => onOpenSource!(uri),
                  borderRadius: BorderRadius.circular(Radii.control),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.touch),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            sourceLabel(uri),
                            style: type.caption.copyWith(color: colors.ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: Space.tight),
                        Icon(
                          ClutchIcons.openInNew,
                          size: Space.screen,
                          color: colors.inkSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.amountPaise,
    this.note,
  });

  final String label;
  final int amountPaise;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final type = context.type;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: type.body),
              if (note != null && note!.isNotEmpty) ...[
                const SizedBox(height: Space.xxs),
                Text(note!, style: type.caption),
              ],
            ],
          ),
        ),
        const SizedBox(width: Space.md),
        Money(
          amountPaise,
          role: MoneyRole.body,
          tone: MoneyTone.bySign,
          signed: true,
        ),
      ],
    );
  }
}
