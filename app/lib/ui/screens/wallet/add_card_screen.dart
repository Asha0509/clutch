import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Add card flow: search the card catalogue, pick a card, choose network (when
/// multiple or when the catalogue card has none), toggle RuPay UPI linkage
/// (RuPay only), and save via [ClutchRepository.saveCard].
class AddCardScreen extends ConsumerStatefulWidget {
  const AddCardScreen({
    super.key,
    this.onSaved,
    this.initialBank,
    this.initialLast4,
    this.catalogueOptions = const [],
  });

  final ValueChanged<UserCard>? onSaved;
  final String? initialBank;
  final String? initialLast4;
  final List<CatalogueCardSummary> catalogueOptions;

  @override
  ConsumerState<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends ConsumerState<AddCardScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _last4 = TextEditingController();

  List<CatalogueCardSummary> _catalogue = const [];
  bool _loading = true;
  bool _showAllCatalogue = false;
  CatalogueCardSummary? _selected;

  CardNetwork _network = CardNetwork.visa;
  bool _upiLinked = false;
  bool _isDefault = false;
  bool _paysInFull = true;
  final Set<String> _conditionsOff = {};
  int _billingDay = 15;
  int _dueDay = 5;
  int _anniversaryMonth = 1;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialLast4 != null) {
      _last4.text = widget.initialLast4!;
    }
    if (widget.initialBank != null && widget.catalogueOptions.isEmpty) {
      _search.text = widget.initialBank!;
    }
    Future.microtask(() => _runSearch(_search.text));
  }

  Future<void> _runSearch(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final items = await repo.searchCatalogue(query.trim());
      if (!mounted) return;
      setState(() {
        _catalogue = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load card catalogue.';
      });
    }
  }

  void _pickCatalogueCard(CatalogueCardSummary card) {
    final available = card.networks.isEmpty
        ? CardNetwork.values
        : card.networks;
    setState(() {
      _selected = card;
      _network = available.first;
      _upiLinked = false;
      _conditionsOff.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    final selected = _selected;
    if (selected == null || _saving) return;
    final digits = _last4.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 4) {
      setState(() => _error = 'Enter the last 4 digits on your card.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final card = UserCard(
      id: '${selected.id}-$digits',
      catalogueCardId: selected.id,
      bank: selected.bank,
      name: selected.name,
      last4: digits,
      network: _network,
      billingDay: _billingDay,
      dueDay: _dueDay,
      anniversaryMonth: _anniversaryMonth,
      isDefault: _isDefault,
      paysInFull: _paysInFull,
      upiLinked: _network == CardNetwork.rupay && _upiLinked,
      conditionsOff: Set.unmodifiable(_conditionsOff),
    );
    try {
      await ref.read(clutchRepositoryProvider).saveCard(card);
      if (!mounted) return;
      setState(() => _saving = false);
      if (widget.onSaved != null) {
        widget.onSaved!(card);
      } else {
        Navigator.of(context).pop(card);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save this card. Try again.';
      });
    }
  }

  String _networkLabel(CardNetwork n) => switch (n) {
    CardNetwork.visa => 'Visa',
    CardNetwork.mastercard => 'Mastercard',
    CardNetwork.rupay => 'RuPay',
    CardNetwork.amex => 'Amex',
    CardNetwork.diners => 'Diners',
  };

  @override
  void dispose() {
    _search.dispose();
    _last4.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(
        title: Text(selected == null ? 'Add a card' : 'Card details'),
        leading: selected != null
            ? IconButton(
                onPressed: () => setState(() => _selected = null),
                tooltip: 'Back to card search',
                icon: const Icon(ClutchIcons.arrowBack),
              )
            : null,
      ),
      body: selected == null
          ? _buildSearchBody(colors, type)
          : _buildDetailsBody(selected, colors, type),
      bottomNavigationBar: selected == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.background,
                  border: Border(
                    top: BorderSide(
                      color: colors.hairline,
                      width: Space.hairline,
                    ),
                  ),
                ),
                padding: const EdgeInsets.all(Space.md),
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? SizedBox(
                          width: Space.screen,
                          height: Space.screen,
                          child: CircularProgressIndicator(
                            strokeWidth: Space.xxs,
                            color: colors.onPrimary,
                          ),
                        )
                      : Text('Save ${selected.bank} ${selected.name}'),
                ),
              ),
            ),
    );
  }

  Widget _buildSearchBody(ClutchColors colors, ClutchType type) {
    if (widget.catalogueOptions.isNotEmpty && !_showAllCatalogue) {
      return ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text(
              'Which ${widget.initialBank ?? 'bank'} card is this?',
              style: type.title,
            ),
          ),
          if (widget.initialLast4 != null) ...[
            const SizedBox(height: Space.xxs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text(
                'Card ending ••${widget.initialLast4}',
                style: type.caption,
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          const Divider(),
          for (final item in widget.catalogueOptions) ...[
            ListTile(
              leading: Container(
                width: Space.accentBar,
                height: Space.lg,
                decoration: BoxDecoration(
                  color: BankAccents.of(item.bank),
                  borderRadius: BorderRadius.circular(Radii.full),
                ),
              ),
              title: Text('${item.bank} ${item.name}'),
              trailing: Icon(
                ClutchIcons.chevronRight,
                size: Space.screen,
                color: colors.inkSecondary,
              ),
              onTap: () => _pickCatalogueCard(item),
            ),
            const Divider(),
          ],
          ListTile(
            title: const Text('Not listed'),
            subtitle: const Text('Search the full card catalogue'),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: () => setState(() => _showAllCatalogue = true),
          ),
          const Divider(),
        ],
      );
    }

    return Column(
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
            controller: _search,
            onChanged: _runSearch,
            decoration: const InputDecoration(
              hintText: 'Search bank or card name',
              prefixIcon: Icon(ClutchIcons.search),
            ),
          ),
        ),
        const Divider(),
        Expanded(
          child: _loading
              ? const Center(child: SizedBox.shrink())
              : ListView.separated(
                  itemCount: _catalogue.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = _catalogue[index];
                    return ListTile(
                      leading: Container(
                        width: Space.accentBar,
                        height: Space.lg,
                        decoration: BoxDecoration(
                          color: BankAccents.of(item.bank),
                          borderRadius: BorderRadius.circular(Radii.full),
                        ),
                      ),
                      title: Text('${item.bank} ${item.name}'),
                      subtitle: Text(
                        item.annualFeePaise == 0
                            ? 'Lifetime free'
                            : 'Annual fee ${formatRupees(item.annualFeePaise)}',
                      ),
                      trailing: Icon(
                        ClutchIcons.chevronRight,
                        size: Space.screen,
                        color: colors.inkSecondary,
                      ),
                      onTap: () => _pickCatalogueCard(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetailsBody(
    CatalogueCardSummary selected,
    ClutchColors colors,
    ClutchType type,
  ) {
    final networkChoices = selected.networks.isEmpty
        ? CardNetwork.values
        : selected.networks;
    final showNetworkPicker =
        selected.networks.isEmpty || selected.networks.length > 1;

    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.tight,
            Space.screen,
            Space.md,
          ),
          child: Row(
            children: [
              Container(
                width: Space.accentBar,
                height: Space.lg,
                decoration: BoxDecoration(
                  color: BankAccents.of(selected.bank),
                  borderRadius: BorderRadius.circular(Radii.full),
                ),
              ),
              const SizedBox(width: Space.item),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selected.bank} ${selected.name}',
                      style: type.title,
                    ),
                    Text(
                      'Never enter full card number, CVV, or PIN.',
                      style: type.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: TextField(
            controller: _last4,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: const InputDecoration(
              labelText: 'Last 4 digits',
              hintText: '4321',
            ),
          ),
        ),
        if (showNetworkPicker) ...[
          const SizedBox(height: Space.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Card network', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(
                  color: colors.hairline,
                  width: Space.hairline,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    for (var i = 0; i < networkChoices.length; i++) ...[
                      if (i > 0)
                        VerticalDivider(
                          width: Space.hairline,
                          thickness: Space.hairline,
                          color: colors.hairline,
                        ),
                      Expanded(
                        child: Material(
                          color: _network == networkChoices[i]
                              ? colors.surfaceMuted
                              : Colors.transparent,
                          child: InkWell(
                            onTap: () => setState(() {
                              _network = networkChoices[i];
                              if (_network != CardNetwork.rupay) {
                                _upiLinked = false;
                              }
                            }),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: Space.touch,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Space.xs,
                                  ),
                                  child: Text(
                                    _networkLabel(networkChoices[i]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: type.caption.copyWith(
                                      color: _network == networkChoices[i]
                                          ? colors.ink
                                          : colors.inkSecondary,
                                      fontWeight: _network == networkChoices[i]
                                          ? FontWeight.w500
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        if (_network == CardNetwork.rupay) ...[
          const SizedBox(height: Space.md),
          const Divider(),
          SwitchListTile(
            title: const Text('Linked to a UPI app?'),
            subtitle: const Text(
              'RuPay credit cards linked to UPI can pay merchants on UPI QR.',
            ),
            value: _upiLinked,
            onChanged: (v) => setState(() => _upiLinked = v),
          ),
        ],
        if (selected.conditions.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          const Divider(),
          for (final condition in selected.conditions) ...[
            SwitchListTile(
              title: Text(condition.label),
              value: !_conditionsOff.contains(condition.id),
              onChanged: (on) => setState(() {
                if (on) {
                  _conditionsOff.remove(condition.id);
                } else {
                  _conditionsOff.add(condition.id);
                }
              }),
            ),
            const Divider(),
          ],
        ],
        const SizedBox(height: Space.md),
        const Divider(),
        SwitchListTile(
          title: const Text('Set as default card'),
          subtitle: const Text(
            'Clutch compares savings against your default card.',
          ),
          value: _isDefault,
          onChanged: (v) => setState(() => _isDefault = v),
        ),
        const Divider(),
        SwitchListTile(
          title: const Text('Pay statement in full each month'),
          subtitle: const Text(
            'Used to value extra interest-free days on ties.',
          ),
          value: _paysInFull,
          onChanged: (v) => setState(() => _paysInFull = v),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.md,
            Space.screen,
            Space.tight,
          ),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _billingDay,
                  decoration: const InputDecoration(labelText: 'Billing day'),
                  items: [
                    for (var d = 1; d <= 28; d++)
                      DropdownMenuItem(value: d, child: Text('$d')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _billingDay = v);
                  },
                ),
              ),
              const SizedBox(width: Space.item),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _dueDay,
                  decoration: const InputDecoration(labelText: 'Due day'),
                  items: [
                    for (var d = 1; d <= 28; d++)
                      DropdownMenuItem(value: d, child: Text('$d')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _dueDay = v);
                  },
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.tight,
            Space.screen,
            0,
          ),
          child: DropdownButtonFormField<int>(
            initialValue: _anniversaryMonth,
            decoration: const InputDecoration(labelText: 'Renewal month'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('January')),
              DropdownMenuItem(value: 2, child: Text('February')),
              DropdownMenuItem(value: 3, child: Text('March')),
              DropdownMenuItem(value: 4, child: Text('April')),
              DropdownMenuItem(value: 5, child: Text('May')),
              DropdownMenuItem(value: 6, child: Text('June')),
              DropdownMenuItem(value: 7, child: Text('July')),
              DropdownMenuItem(value: 8, child: Text('August')),
              DropdownMenuItem(value: 9, child: Text('September')),
              DropdownMenuItem(value: 10, child: Text('October')),
              DropdownMenuItem(value: 11, child: Text('November')),
              DropdownMenuItem(value: 12, child: Text('December')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _anniversaryMonth = v);
            },
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.item),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text(
              _error!,
              style: type.caption.copyWith(color: colors.negative),
            ),
          ),
        ],
      ],
    );
  }
}
