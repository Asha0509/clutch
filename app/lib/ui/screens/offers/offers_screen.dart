import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Offers screen: active card offers filtered by merchant or card, using
/// hairline-divided rows on warm paper.
class OffersScreen extends ConsumerStatefulWidget {
  const OffersScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends ConsumerState<OffersScreen> {
  final TextEditingController _search = TextEditingController();
  List<OfferSummary> _offers = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(''));
  }

  Future<void> _load(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref
          .read(clutchRepositoryProvider)
          .offers(query: query.trim().isEmpty ? null : query.trim());
      if (!mounted) return;
      setState(() {
        _offers = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load offers.';
      });
    }
  }

  void _openOffer(OfferSummary offer) {
    final loc = Routes.offer(offer.id);
    if (widget.onNavigate != null) {
      widget.onNavigate!(loc);
      return;
    }
    context.push(loc, extra: offer);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Offers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.md,
            ),
            child: TextField(
              controller: _search,
              onChanged: _load,
              decoration: const InputDecoration(
                hintText: 'Filter by store or bank',
                prefixIcon: Icon(ClutchIcons.search),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: _error != null
                ? Padding(
                    padding: const EdgeInsets.all(Space.screen),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_error!, style: type.body),
                        const SizedBox(height: Space.item),
                        OutlinedButton(
                          onPressed: () => _load(_search.text),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : _loading
                ? const SizedBox.shrink()
                : _offers.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.screen),
                    child: Text(
                      'No matching offers right now.',
                      style: type.caption,
                    ),
                  )
                : ListView.separated(
                    itemCount: _offers.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final offer = _offers[index];
                      return InkWell(
                        onTap: () => _openOffer(offer),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                            vertical: Space.item,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: Space.xxs),
                                child: Container(
                                  width: Space.accentBar,
                                  height: Space.lg,
                                  decoration: BoxDecoration(
                                    color: BankAccents.of(offer.bank),
                                    borderRadius: BorderRadius.circular(
                                      Radii.full,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: Space.item),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      offer.merchant,
                                      style: type.bodyStrong,
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      offer.headline,
                                      style: type.body.copyWith(
                                        color: colors.inkSecondary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: Space.xs),
                                    Text(
                                      '${offer.eligibleCardLabels.join(', ')} · Until ${shortDate(offer.validTo)}',
                                      style: type.caption,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: Space.tight),
                              Icon(
                                ClutchIcons.chevronRight,
                                size: Space.screen,
                                color: colors.inkSecondary,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 1,
        onSelect: widget.onNavigate == null
            ? null
            : (index) {
                const routes = [
                  Routes.home,
                  Routes.offers,
                  Routes.wallet,
                  Routes.insights,
                ];
                widget.onNavigate!(routes[index]);
              },
      ),
    );
  }
}
