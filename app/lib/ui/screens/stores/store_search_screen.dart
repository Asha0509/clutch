import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Store search screen: search merchants via [ClutchRepository.searchStores]
/// and open Pay with the selected [Merchant].
class StoreSearchScreen extends ConsumerStatefulWidget {
  const StoreSearchScreen({super.key, this.onSelected});

  final ValueChanged<Merchant>? onSelected;

  @override
  ConsumerState<StoreSearchScreen> createState() => _StoreSearchScreenState();
}

class _StoreSearchScreenState extends ConsumerState<StoreSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Merchant> _results = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;
  bool _didInitParams = false;
  int? _initialAmountPaise;
  bool _autoSelectExact = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitParams) return;
    _didInitParams = true;
    final params = GoRouter.maybeOf(context) == null
        ? null
        : GoRouterState.of(context).uri.queryParameters;
    final q = params?['q']?.trim() ?? '';
    final amtRupees = int.tryParse(params?['amount']?.trim() ?? '');
    if (amtRupees != null && amtRupees > 0) {
      _initialAmountPaise = rupees(amtRupees);
    }
    if (q.isNotEmpty) {
      _controller.text = q;
      _autoSelectExact = true;
    }
    Future.microtask(() => _search(q));
  }

  Future<void> _search(String query) async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final items = await repo.searchStores(query.trim());
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = items;
        _loading = false;
      });
      if (_autoSelectExact) {
        _autoSelectExact = false;
        final trimmed = query.trim().toLowerCase();
        final exact = items
            .where((m) => m.name.toLowerCase() == trimmed)
            .firstOrNull;
        if (exact != null) {
          _pick(exact);
        } else if (items.length == 1) {
          _pick(items.first);
        }
      }
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Could not search stores. Try again.';
      });
    }
  }

  void _pick(Merchant merchant) {
    final resolved =
        _initialAmountPaise != null && merchant.qrAmountPaise == null
        ? Merchant(
            name: merchant.name,
            category: merchant.category,
            upiId: merchant.upiId,
            mcc: merchant.mcc,
            confidence: merchant.confidence,
            isPerson: merchant.isPerson,
            qrAmountPaise: _initialAmountPaise,
          )
        : merchant;
    if (widget.onSelected != null) {
      widget.onSelected!(resolved);
      return;
    }
    context.go('${Routes.pay}?channel=online', extra: resolved);
  }

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final query = _controller.text.trim();
    final hasExact = _results.any(
      (m) => m.name.toLowerCase() == query.toLowerCase(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Search store')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.md,
            ),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                setState(() {});
                _search(v);
              },
              decoration: InputDecoration(
                hintText: 'Store or brand name',
                prefixIcon: const Icon(ClutchIcons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                          _search('');
                        },
                        tooltip: 'Clear search',
                        icon: const Icon(ClutchIcons.close),
                      ),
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
                          onPressed: () => _search(query),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : _loading
                ? ListView.separated(
                    itemCount: 4,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, _) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                        vertical: Space.md,
                      ),
                      child: FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 0.45,
                        child: Container(
                          height: Space.md,
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(Radii.xs),
                          ),
                        ),
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      if (_results.isEmpty && query.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(Space.screen),
                          child: Text(
                            'Type a store name to check your best card.',
                            style: type.caption,
                          ),
                        ),
                      for (final merchant in _results) ...[
                        ListTile(
                          title: Text(merchant.name),
                          subtitle: Text(_categoryLabel(merchant.category)),
                          trailing: Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                          onTap: () => _pick(merchant),
                        ),
                        const Divider(),
                      ],
                      if (query.isNotEmpty && !hasExact) ...[
                        ListTile(
                          leading: const Icon(ClutchIcons.storefront),
                          title: Text('Use "$query"'),
                          subtitle: const Text('Other category'),
                          trailing: Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                          onTap: () => _pick(
                            Merchant(
                              name: query,
                              category: SpendCategory.other,
                              confidence: 0.5,
                            ),
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
