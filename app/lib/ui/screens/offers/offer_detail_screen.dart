import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Offer detail screen: terms, eligible cards, validity, freshness, and source
/// link for a single [OfferSummary].
class OfferDetailScreen extends ConsumerStatefulWidget {
  const OfferDetailScreen({
    super.key,
    required this.offerId,
    this.initialOffer,
  });

  final String offerId;
  final OfferSummary? initialOffer;

  @override
  ConsumerState<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends ConsumerState<OfferDetailScreen> {
  OfferSummary? _offer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialOffer != null) {
      _offer = widget.initialOffer;
      _loading = false;
    } else {
      Future.microtask(_load);
    }
  }

  Future<void> _load() async {
    try {
      final all = await ref.read(clutchRepositoryProvider).offers();
      if (!mounted) return;
      setState(() {
        _offer = all.where((o) => o.id == widget.offerId).firstOrNull;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final offer = _offer;

    return Scaffold(
      appBar: AppBar(title: Text(offer?.merchant ?? 'Offer')),
      body: _loading
          ? const SizedBox.shrink()
          : offer == null
          ? Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Text('Offer not found.', style: type.body),
            )
          : ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(Radii.surface),
                      border: Border.all(
                        color: colors.hairline,
                        width: Space.hairline,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.screen),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: Space.accentBar,
                                height: Space.lg,
                                decoration: BoxDecoration(
                                  color: BankAccents.of(offer.bank),
                                  borderRadius: BorderRadius.circular(
                                    Radii.full,
                                  ),
                                ),
                              ),
                              const SizedBox(width: Space.item),
                              Expanded(
                                child: Text(offer.merchant, style: type.title),
                              ),
                            ],
                          ),
                          const SizedBox(height: Space.item),
                          Text(offer.headline, style: type.bodyStrong),
                          const SizedBox(height: Space.tight),
                          Text(
                            'Valid until ${shortDate(offer.validTo)}',
                            style: type.caption,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.lg),
                const Divider(),
                if (offer.minSpendPaise != null) ...[
                  _TermRow(
                    label: 'Minimum spend',
                    value: formatRupees(offer.minSpendPaise!),
                  ),
                  const Divider(),
                ],
                if (offer.maxDiscountPaise != null) ...[
                  _TermRow(
                    label: 'Maximum discount',
                    value: formatRupees(offer.maxDiscountPaise!),
                  ),
                  const Divider(),
                ],
                _TermRow(
                  label: 'Eligible cards',
                  value: offer.eligibleCardLabels.join(', '),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        checkedAgo(offer.checkedAt, now),
                        style: type.caption,
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        sourceLabel(offer.sourceUrl),
                        style: type.caption.copyWith(color: colors.ink),
                      ),
                      const SizedBox(height: Space.tight),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => openBankLink(
                          context,
                          ref.read(clutchRepositoryProvider),
                          offer.sourceUrl,
                        ),
                        child: const Text("Read it on the bank's site"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _TermRow extends StatelessWidget {
  const _TermRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.screen,
        vertical: Space.md,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: type.caption)),
          const SizedBox(width: Space.md),
          Flexible(
            child: Text(
              value,
              style: type.bodyStrong,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
