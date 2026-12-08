import 'dart:async';

import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import 'confirm_sheet.dart';

/// Pay screen: tells the user, before they pay, which of their own cards or
/// payment methods saves the most, and why.
///
/// Focal point: [SuggestionPanel] — the only raised surface on the screen.
class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({
    super.key,
    this.initialAmountPaise = 0,
    this.initialMerchant,
    this.initialChannel = PayChannel.cardTap,
    this.onOpenGallery,
  });

  final int initialAmountPaise;
  final Merchant? initialMerchant;
  final PayChannel initialChannel;
  final VoidCallback? onOpenGallery;

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  late int _amountPaise = widget.initialAmountPaise;
  late Merchant? _merchant = widget.initialMerchant;
  late PayChannel _channel = widget.initialChannel;
  bool _isInternational = false;

  Recommendation? _recommendation;
  bool _loading = false;
  bool _paymentStarted = false;
  bool _storeLinkUnavailable = false;
  String? _error;
  int _requestId = 0;
  Timer? _amountDebounce;

  @override
  void dispose() {
    _amountDebounce?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final merchant = _merchant;
    if (_amountPaise > 0 && merchant != null && !merchant.isPerson) {
      Future.microtask(_loadRecommendation);
    }
  }

  Purchase? _currentPurchase() {
    final merchant = _merchant;
    if (merchant == null) return null;
    return Purchase(
      amountPaise: _amountPaise,
      merchant: merchant,
      channel: _channel,
      at: ref.read(clockProvider)(),
      isInternational: _isInternational,
    );
  }

  Future<void> _loadRecommendation() async {
    final purchase = _currentPurchase();
    if (purchase == null || _amountPaise <= 0 || purchase.merchant.isPerson) {
      setState(() {
        _recommendation = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final rec = await repo.recommend(purchase);
      if (!mounted || id != _requestId) return;
      final previousBest = _recommendation?.best.methodId;
      if (previousBest != null && previousBest != rec.best.methodId) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _recommendation = rec;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Could not load a recommendation. Check your connection.';
      });
    }
  }

  Future<void> _pickMerchant() async {
    final repo = ref.read(clutchRepositoryProvider);
    final selected = await showModalBottomSheet<Merchant>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) =>
          _MerchantPickerSheet(repository: repo, current: _merchant),
    );
    if (selected != null && mounted) {
      setState(() {
        _merchant = selected;
        _paymentStarted = false;
        _storeLinkUnavailable = false;
      });
      _loadRecommendation();
    }
  }

  Future<void> _onScanTap() async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(Routes.scan);
      return;
    }
    final repo = ref.read(clutchRepositoryProvider);
    final merchant = await repo.resolveScan('upi://pay?pa=croma@hdfc&pn=Croma');
    if (!mounted) return;
    setState(() {
      _merchant = merchant;
      if (merchant.qrAmountPaise != null && merchant.qrAmountPaise! > 0) {
        _amountPaise = merchant.qrAmountPaise!;
      }
      _channel = PayChannel.upiQr;
    });
    _loadRecommendation();
  }

  void _openWorking(PayOption option) {
    final rec = _recommendation;
    if (rec == null) return;
    showWorkingSheet(
      context,
      option: option,
      checkedAt: rec.checkedAt,
      now: ref.read(clockProvider)(),
      catalogueVersion: rec.catalogueVersion,
      sources: rec.sources,
      merchantName: _merchant?.name,
    );
  }

  Future<void> _openConfirm({PayOption? initialSelection}) async {
    if (_paymentStarted) return;
    final rec = _recommendation;
    final purchase = _currentPurchase();
    if (rec == null || purchase == null) return;
    final repo = ref.read(clutchRepositoryProvider);
    await showConfirmSheet(
      context,
      purchase: purchase,
      recommendation: rec,
      initialSelection: initialSelection,
      onConfirm: (option) async {
        await repo.confirmPayment(purchase, methodId: option.methodId);
        ref.invalidate(closestRewardsProvider);
      },
      onRate: (problem) => repo.rateSuggestion(
        purchase,
        suggestedMethodId: rec.best.methodId,
        problem: problem,
      ),
    );
  }

  Future<void> _openUpiApp() async {
    final merchant = _merchant;
    final purchase = _currentPurchase();
    final rec = _recommendation;
    if (merchant == null || _amountPaise <= 0) return;
    final repo = ref.read(clutchRepositoryProvider);
    if (purchase != null && rec != null && !_paymentStarted) {
      await repo.startPayment(purchase, suggestedMethodId: rec.best.methodId);
      if (mounted) setState(() => _paymentStarted = true);
    }
    final opened = await repo.openPayApp(merchant, _amountPaise);
    if (!mounted) return;
    if (opened) {
      GoRouter.maybeOf(context)?.go(Routes.home);
      return;
    }
    final upiId = merchant.upiId;
    if (upiId != null && upiId.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: upiId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No UPI app opened. Copied $upiId')),
      );
    }
  }

  Future<void> _startCardTapPayment() async {
    final purchase = _currentPurchase();
    final rec = _recommendation;
    if (purchase == null || rec == null) return;
    final repo = ref.read(clutchRepositoryProvider);
    if (!_paymentStarted) {
      await repo.startPayment(purchase, suggestedMethodId: rec.best.methodId);
      if (mounted) setState(() => _paymentStarted = true);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("We'll confirm when your bank's SMS arrives"),
      ),
    );
    GoRouter.maybeOf(context)?.go(Routes.home);
  }

  Future<void> _openStoreApp() async {
    final merchant = _merchant;
    final purchase = _currentPurchase();
    final rec = _recommendation;
    if (merchant == null) return;
    final repo = ref.read(clutchRepositoryProvider);
    final opened = await repo.openStore(merchant.name);
    if (!mounted) return;
    if (!opened) {
      setState(() => _storeLinkUnavailable = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No direct store link for ${merchant.name} yet.'),
        ),
      );
      return;
    }
    if (purchase != null && rec != null && !_paymentStarted) {
      await repo.startPayment(purchase, suggestedMethodId: rec.best.methodId);
      if (mounted) setState(() => _paymentStarted = true);
    }
    if (!mounted) return;
    GoRouter.maybeOf(context)?.go(Routes.home);
  }

  Future<void> _confirmCategory() async {
    final merchant = _merchant;
    if (merchant == null) return;
    final picked = await showModalBottomSheet<SpendCategory>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _CategoryPickerSheet(
        current: merchant.category,
        labelOf: _categoryLabel,
      ),
    );
    if (picked == null || !mounted) return;
    final repo = ref.read(clutchRepositoryProvider);
    await repo.setMerchantCategory(merchant, picked);
    if (!mounted) return;
    setState(() {
      _merchant = Merchant(
        name: merchant.name,
        category: picked,
        upiId: merchant.upiId,
        mcc: merchant.mcc,
        confidence: 1.0,
        isPerson: merchant.isPerson,
        qrAmountPaise: merchant.qrAmountPaise,
      );
    });
    _loadRecommendation();
  }

  String _channelLabel(PayChannel channel) => switch (channel) {
    PayChannel.cardTap => 'Card tap',
    PayChannel.upiQr => 'UPI QR',
    PayChannel.online => 'Online',
    PayChannel.netBanking => 'Net banking',
  };

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final now = ref.watch(clockProvider)();
    final rec = _recommendation;
    final merchant = _merchant;
    final canConfirm =
        !_loading &&
        _error == null &&
        merchant != null &&
        !merchant.isPerson &&
        _amountPaise > 0 &&
        rec != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay'),
        actions: [
          if (widget.onOpenGallery != null)
            TextButton(
              onPressed: widget.onOpenGallery,
              child: const Text('Gallery'),
            ),
          Padding(
            padding: const EdgeInsets.only(right: Space.md),
            child: TextButton.icon(
              onPressed: _onScanTap,
              style: TextButton.styleFrom(
                backgroundColor: colors.brandOrange,
                foregroundColor: colors.onBrandOrange,
                minimumSize: const Size(Space.touch, Space.touch),
                padding: const EdgeInsets.symmetric(horizontal: Space.item),
              ),
              icon: const Icon(ClutchIcons.qrCodeScanner, size: Space.screen),
              label: const Text('Scan'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.tight,
            ),
            child: AmountField(
              initialPaise: _amountPaise,
              onChangedPaise: (paise) {
                setState(() {
                  _amountPaise = paise;
                  _paymentStarted = false;
                });
                _amountDebounce?.cancel();
                _amountDebounce = Timer(Motion.fast, () {
                  if (mounted) _loadRecommendation();
                });
              },
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.md,
            ),
            child: Row(
              children: [
                for (final quick in const [500, 1000, 2500, 5000]) ...[
                  ChoiceChip(
                    label: Text(formatRupees(rupees(quick))),
                    selected: _amountPaise == rupees(quick),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _amountPaise = rupees(quick);
                        _paymentStarted = false;
                      });
                      _loadRecommendation();
                    },
                  ),
                  const SizedBox(width: Space.tight),
                ],
              ],
            ),
          ),
          const Divider(),
          InkWell(
            onTap: _pickMerchant,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Space.touch),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.screen,
                  vertical: Space.item,
                ),
                child: Row(
                  children: [
                    Icon(
                      merchant == null
                          ? ClutchIcons.search
                          : merchant.isPerson
                          ? ClutchIcons.person
                          : ClutchIcons.storefront,
                      size: Space.screen,
                      color: colors.inkSecondary,
                    ),
                    const SizedBox(width: Space.item),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            merchant?.name ?? 'Scan or search a store',
                            style: type.bodyStrong,
                          ),
                          if (merchant?.upiId != null &&
                              merchant!.upiId!.isNotEmpty)
                            Text(
                              merchant.upiId!,
                              style: type.micro,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            merchant == null
                                ? 'Choose where you are paying'
                                : merchant.isPerson
                                ? 'Personal UPI'
                                : _categoryLabel(merchant.category),
                            style: type.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      merchant == null ? 'Choose' : 'Change',
                      style: type.caption.copyWith(color: colors.ink),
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
          const Divider(),
          if (merchant != null &&
              !merchant.isPerson &&
              merchant.confidence < 0.7) ...[
            InkWell(
              onTap: _confirmCategory,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.touch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.screen,
                    vertical: Space.item,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: Space.xs,
                        height: Space.xs,
                        decoration: BoxDecoration(
                          color: colors.warning,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: Space.item),
                      Expanded(
                        child: Text(
                          'Confirm category · ${_categoryLabel(merchant.category)}',
                          style: type.caption.copyWith(color: colors.ink),
                        ),
                      ),
                      Text(
                        'Change',
                        style: type.section.copyWith(color: colors.ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.item,
              Space.screen,
              0,
            ),
            child: _ChannelBar(
              selected: _channel,
              labelOf: _channelLabel,
              onChanged: (channel) {
                setState(() {
                  _channel = channel;
                  if (_channel == PayChannel.upiQr) _isInternational = false;
                });
                _loadRecommendation();
              },
            ),
          ),
          const SizedBox(height: Space.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey(
                  '${merchant?.name}:${_amountPaise > 0}:${rec?.best.methodId}:$_loading:${_error != null}',
                ),
                child: _buildRecommendationArea(now),
              ),
            ),
          ),
          if (canConfirm &&
              merchant.upiId == null &&
              !_storeLinkUnavailable) ...[
            const SizedBox(height: Space.item),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: OutlinedButton.icon(
                onPressed: _openStoreApp,
                icon: const Icon(ClutchIcons.openInNew, size: Space.screen),
                label: Text('Open ${merchant.name}'),
              ),
            ),
          ],
          if (rec != null &&
              !_loading &&
              _error == null &&
              merchant != null &&
              !merchant.isPerson &&
              rec.note != null &&
              rec.note!.isNotEmpty) ...[
            const SizedBox(height: Space.item),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    ClutchIcons.info,
                    size: Space.md,
                    color: colors.inkSecondary,
                  ),
                  const SizedBox(width: Space.tight),
                  Expanded(child: Text(rec.note!, style: type.caption)),
                ],
              ),
            ),
          ],
          if (rec != null &&
              !_loading &&
              _error == null &&
              merchant != null &&
              !merchant.isPerson &&
              rec.others.isNotEmpty) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text('Other options', style: type.section),
            ),
            const SizedBox(height: Space.tight),
            const Divider(),
            for (final option in rec.others) ...[
              MethodRow(option: option, onTap: () => _openWorking(option)),
              const Divider(),
            ],
          ],
          if (merchant != null &&
              !merchant.isPerson &&
              _channel != PayChannel.upiQr) ...[
            const SizedBox(height: Space.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Foreign currency / international merchant',
                  style: type.caption.copyWith(color: colors.inkSecondary),
                ),
                value: _isInternational,
                onChanged: (v) {
                  setState(() => _isInternational = v ?? false);
                  _loadRecommendation();
                },
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(
              top: BorderSide(color: colors.hairline, width: Space.hairline),
            ),
          ),
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (merchant?.upiId != null && _amountPaise > 0) ...[
                FilledButton(
                  onPressed: _openUpiApp,
                  child: const Text('Pay in UPI app'),
                ),
                const SizedBox(height: Space.tight),
                if (canConfirm)
                  OutlinedButton(
                    onPressed: _startCardTapPayment,
                    child: const Text("I'll tap my card"),
                  ),
              ] else ...[
                FilledButton(
                  onPressed: canConfirm ? _startCardTapPayment : null,
                  child: Text(
                    canConfirm
                        ? _channel == PayChannel.online
                              ? "I'll pay online (${rec.best.label})"
                              : "I'll tap my card (${rec.best.label})"
                        : merchant == null
                        ? 'Choose a store to continue'
                        : 'Enter amount to continue',
                  ),
                ),
              ],
              if (canConfirm && !_paymentStarted) ...[
                const SizedBox(height: Space.xxs),
                TextButton(
                  onPressed: () => _openConfirm(),
                  child: const Text('Already paid? Record it now'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationArea(DateTime now) {
    final colors = context.colors;
    final type = context.type;
    final merchant = _merchant;

    if (merchant == null) {
      return Container(
        padding: const EdgeInsets.all(Space.screen),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.surface),
          border: Border.all(color: colors.hairline, width: Space.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Scan or search a store', style: type.bodyStrong),
            const SizedBox(height: Space.xs),
            Text(
              'Pick a store and enter an amount to see which card saves the most.',
              style: type.caption,
            ),
          ],
        ),
      );
    }

    if (merchant.isPerson) {
      return Container(
        padding: const EdgeInsets.all(Space.screen),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.surface),
          border: Border.all(color: colors.hairline, width: Space.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pay from your bank account', style: type.title),
            const SizedBox(height: Space.tight),
            Text(
              'Credit cards cannot pay personal UPI IDs. Use UPI from a bank account for ${merchant.name}.',
              style: type.body.copyWith(color: colors.inkSecondary),
            ),
          ],
        ),
      );
    }

    if (_amountPaise <= 0) {
      return Container(
        padding: const EdgeInsets.all(Space.screen),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.surface),
          border: Border.all(color: colors.hairline, width: Space.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter an amount', style: type.bodyStrong),
            const SizedBox(height: Space.xs),
            Text(
              'Clutch checks your cards, caps, and current offers for ${merchant.name}.',
              style: type.caption,
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(Space.screen),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.surface),
          border: Border.all(color: colors.hairline, width: Space.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ClutchIcons.wifiOff,
                  size: Space.screen,
                  color: colors.inkSecondary,
                ),
                const SizedBox(width: Space.tight),
                Expanded(
                  child: Text('Could not check cards', style: type.bodyStrong),
                ),
              ],
            ),
            const SizedBox(height: Space.tight),
            Text(_error!, style: type.caption),
            const SizedBox(height: Space.item),
            TextButton(
              onPressed: _loadRecommendation,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    return SuggestionPanel(
      option: _recommendation?.best,
      checkedAt: _recommendation?.checkedAt,
      now: now,
      isLoading: _loading || _recommendation == null,
      onOpenWorking: _recommendation == null
          ? null
          : () => _openWorking(_recommendation!.best),
    );
  }
}

class _ChannelBar extends StatelessWidget {
  const _ChannelBar({
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final PayChannel selected;
  final String Function(PayChannel) labelOf;
  final ValueChanged<PayChannel> onChanged;

  static const _channels = [
    PayChannel.cardTap,
    PayChannel.upiQr,
    PayChannel.online,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: colors.hairline, width: Space.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < _channels.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                  width: Space.hairline,
                  thickness: Space.hairline,
                  color: colors.hairline,
                ),
              Expanded(
                child: Material(
                  color: _channels[i] == selected
                      ? colors.surfaceMuted
                      : Colors.transparent,
                  child: InkWell(
                    onTap: () => onChanged(_channels[i]),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: Space.touch),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.tight,
                          ),
                          child: Text(
                            labelOf(_channels[i]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.caption.copyWith(
                              color: _channels[i] == selected
                                  ? colors.ink
                                  : colors.inkSecondary,
                              fontWeight: _channels[i] == selected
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
    );
  }
}

class _MerchantPickerSheet extends StatefulWidget {
  const _MerchantPickerSheet({required this.repository, this.current});

  final ClutchRepository repository;
  final Merchant? current;

  @override
  State<_MerchantPickerSheet> createState() => _MerchantPickerSheetState();
}

class _MerchantPickerSheetState extends State<_MerchantPickerSheet> {
  final TextEditingController _query = TextEditingController();
  List<Merchant> _results = const [];

  @override
  void initState() {
    super.initState();
    _search('');
  }

  Future<void> _search(String q) async {
    final items = await widget.repository.searchStores(q);
    if (!mounted) return;
    setState(() => _results = items);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + Space.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.xs,
                Space.tight,
                Space.item,
              ),
              child: Row(
                children: [
                  Expanded(child: Text('Choose store', style: type.title)),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: TextField(
                controller: _query,
                onChanged: _search,
                decoration: const InputDecoration(
                  hintText: 'Search store name',
                  prefixIcon: Icon(ClutchIcons.search),
                ),
              ),
            ),
            const SizedBox(height: Space.item),
            const Divider(),
            for (final merchant in _results) ...[
              ListTile(
                title: Text(merchant.name),
                subtitle: Text(
                  merchant.category.name[0].toUpperCase() +
                      merchant.category.name.substring(1),
                ),
                trailing: merchant.name == widget.current?.name
                    ? const Icon(ClutchIcons.check)
                    : null,
                onTap: () => Navigator.of(context).pop(merchant),
              ),
              const Divider(),
            ],
            if (widget.repository.isDemo)
              ListTile(
                leading: const Icon(ClutchIcons.person),
                title: const Text('Ravi Kumar'),
                subtitle: const Text('Personal UPI · ravi.k@okaxis'),
                onTap: () => Navigator.of(context).pop(
                  const Merchant(
                    name: 'Ravi Kumar',
                    category: SpendCategory.other,
                    upiId: 'ravi.k@okaxis',
                    isPerson: true,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPickerSheet extends StatelessWidget {
  const _CategoryPickerSheet({required this.current, required this.labelOf});

  final SpendCategory current;
  final String Function(SpendCategory) labelOf;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.xs,
                Space.tight,
                Space.xs,
              ),
              child: Row(
                children: [
                  Expanded(child: Text('Choose category', style: type.title)),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                itemCount: SpendCategory.values.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final cat = SpendCategory.values[index];
                  return ListTile(
                    title: Text(labelOf(cat)),
                    trailing: cat == current
                        ? const Icon(ClutchIcons.check)
                        : null,
                    onTap: () => Navigator.of(context).pop(cat),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
