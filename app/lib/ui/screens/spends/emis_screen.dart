import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Running and finished EMIs, opened from Spends.
class EmisScreen extends ConsumerStatefulWidget {
  const EmisScreen({super.key, this.emiMonthlyPaise});

  /// Total monthly instalments from [SpendsSummary.emiMonthlyPaise] when
  /// navigated from Spends. When omitted, reads the current month's summary.
  final int? emiMonthlyPaise;

  @override
  ConsumerState<EmisScreen> createState() => _EmisScreenState();
}

class _EmisScreenState extends ConsumerState<EmisScreen> {
  Future<void> _openForm({Emi? existing}) async {
    final repo = ref.read(clutchRepositoryProvider);
    final cards = ref.read(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.read(accountsProvider).value ?? const <BankAccount>[];
    final now = ref.read(clockProvider)();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EmiFormSheet(
        existing: existing,
        cards: cards,
        accounts: accounts,
        now: now,
        onSave: repo.saveEmi,
      ),
    );
    if (saved == true && mounted) {
      ref.invalidate(emisProvider);
    }
  }

  Future<void> _openDetail(Emi emi, DateTime now) async {
    final repo = ref.read(clutchRepositoryProvider);
    final type = context.type;
    final colors = context.colors;
    final over = emi.isOver(now);
    final nextDue = emi.nextDueOn(now);
    final extra = emi.extraCostPaise;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(emi.name, style: type.title)),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              Text(
                '${formatRupees(emi.instalmentPaise)}/mo · ${emi.instalments} instalments',
                style: type.caption,
              ),
              const SizedBox(height: Space.md),
              InsetGroup(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(Space.md),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total paid in the end',
                              style: type.body,
                            ),
                          ),
                          Text(
                            formatRupees(emi.totalPaise),
                            style: type.bodyStrong,
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.tight),
                      if (extra != null)
                        Text(
                          'Costs ${formatRupees(extra)} more than the price',
                          style: type.bodyStrong.copyWith(
                            color: extra > 0 ? colors.negative : colors.ink,
                          ),
                        )
                      else
                        Text(
                          'Add the price to see what it really costs.',
                          style: type.caption,
                        ),
                      if (!over && nextDue != null) ...[
                        const SizedBox(height: Space.tight),
                        Text(
                          '${emi.leftOn(now)} left · ${formatRupees(emi.leftToPayPaise(now))} left · Next ${shortDate(nextDue)}',
                          style: type.caption,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      Navigator.of(sheetCtx).pop();
                      await repo.removeEmi(emi.id);
                      if (mounted) ref.invalidate(emisProvider);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: colors.negative,
                    ),
                    child: const Text('Remove'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      _openForm(existing: emi);
                    },
                    child: const Text('Edit'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final emisAsync = ref.watch(emisProvider);
    final now = ref.watch(clockProvider)();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);
    final summary = ref
        .watch(spendsProvider((from: monthStart, to: monthEnd)))
        .value;
    final monthlyTotal =
        widget.emiMonthlyPaise ?? summary?.emiMonthlyPaise ?? 0;
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(
        title: const Text('EMIs'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.tight),
            child: TextButton(
              onPressed: () => _openForm(),
              child: const Text('Add'),
            ),
          ),
        ],
      ),
      body: emisAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(Space.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Could not load EMIs', style: type.bodyStrong),
              const SizedBox(height: Space.tight),
              OutlinedButton(
                onPressed: () => ref.invalidate(emisProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        data: (emis) {
          final running = [
            for (final e in emis)
              if (!e.isOver(now)) e,
          ];
          final finished = [
            for (final e in emis)
              if (e.isOver(now)) e,
          ];

          return RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.lightImpact();
              ref.invalidate(emisProvider);
            },
            child: ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ClutchColors.light.primary,
                      borderRadius: BorderRadius.circular(Radii.surface),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.screen),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Running EMIs',
                            style: type.caption.copyWith(
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.72,
                              ),
                            ),
                          ),
                          const SizedBox(height: Space.xxs),
                          Text(
                            '${formatRupees(monthlyTotal)} a month',
                            style: type.hero.copyWith(
                              color: ClutchColors.light.onPrimary,
                            ),
                          ),
                          const SizedBox(height: Space.tight),
                          Text(
                            "EMIs aren't added to your spending. Their payments are already in it.",
                            style: type.caption.copyWith(
                              color: ClutchColors.light.onPrimary.withValues(
                                alpha: 0.76,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (emis.isEmpty) ...[
                  const SizedBox(height: Space.md),
                  InsetGroup(
                    padding: const EdgeInsets.all(Space.screen),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('No EMIs added yet', style: type.bodyStrong),
                          const SizedBox(height: Space.xs),
                          Text(
                            'Add a loan or card EMI to see how many instalments are left and what it really costs.',
                            style: type.caption,
                          ),
                          const SizedBox(height: Space.md),
                          FilledButton(
                            onPressed: () => _openForm(),
                            child: const Text('Add EMI'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                if (running.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Active', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      for (final emi in running)
                        _EmiRow(
                          emi: emi,
                          now: now,
                          onTap: () => _openDetail(emi, now),
                        ),
                    ],
                  ),
                ],
                if (finished.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text(
                      'Finished',
                      style: type.section.copyWith(color: colors.inkSecondary),
                    ),
                  ),
                  InsetGroup(
                    children: [
                      for (final emi in finished)
                        _EmiRow(
                          emi: emi,
                          now: now,
                          onTap: () => _openDetail(emi, now),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmiRow extends StatelessWidget {
  const _EmiRow({required this.emi, required this.now, required this.onTap});

  final Emi emi;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final over = emi.isOver(now);
    final nextDue = emi.nextDueOn(now);

    return ListTile(
      title: Text(emi.name, style: type.bodyStrong),
      subtitle: Text(
        over
            ? 'Finished · ${emi.instalments} instalments'
            : '${emi.leftOn(now)} left · ${formatRupees(emi.leftToPayPaise(now))} left'
                  '${nextDue != null ? ' · Next ${shortDate(nextDue)}' : ''}',
        style: type.caption,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${formatRupees(emi.instalmentPaise)}/mo',
            style: type.bodyStrong,
          ),
          const SizedBox(width: Space.xs),
          Icon(
            ClutchIcons.chevronRight,
            size: Space.screen,
            color: colors.inkSecondary,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _EmiFormSheet extends StatefulWidget {
  const _EmiFormSheet({
    required this.cards,
    required this.accounts,
    required this.now,
    required this.onSave,
    this.existing,
  });

  final Emi? existing;
  final List<UserCard> cards;
  final List<BankAccount> accounts;
  final DateTime now;
  final Future<void> Function(Emi emi) onSave;

  @override
  State<_EmiFormSheet> createState() => _EmiFormSheetState();
}

String _formatPaiseForInput(int paise) {
  final whole = paise ~/ 100;
  final frac = paise % 100;
  if (frac == 0) return '$whole';
  return '$whole.${frac.toString().padLeft(2, '0')}';
}

/// Parses a rupee string with up to 2 decimal places into integer paise,
/// without using `double`. Returns null if invalid or empty.
int? _parseRupeesToPaise(String raw) {
  final s = raw.trim().replaceAll(',', '');
  if (s.isEmpty) return null;
  final parts = s.split('.');
  if (parts.length > 2) return null;
  if (parts[0].isEmpty && (parts.length < 2 || parts[1].isEmpty)) return null;
  final wholeStr = parts[0].isEmpty ? '0' : parts[0];
  final whole = int.tryParse(wholeStr);
  if (whole == null || whole < 0) return null;
  var frac = 0;
  if (parts.length == 2 && parts[1].isNotEmpty) {
    final fracStr = parts[1];
    if (fracStr.length > 2) return null;
    final padded = fracStr.length == 1 ? '${fracStr}0' : fracStr;
    final parsed = int.tryParse(padded);
    if (parsed == null || parsed < 0) return null;
    frac = parsed;
  }
  return whole * 100 + frac;
}

final _rupeeInputFormatter = FilteringTextInputFormatter.allow(
  RegExp(r'^\d*\.?\d{0,2}'),
);

class _EmiFormSheetState extends State<_EmiFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _instalment = TextEditingController(
    text: widget.existing != null
        ? _formatPaiseForInput(widget.existing!.instalmentPaise)
        : '',
  );
  late final TextEditingController _count = TextEditingController(
    text: widget.existing != null ? '${widget.existing!.instalments}' : '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.existing?.pricePaise != null
        ? _formatPaiseForInput(widget.existing!.pricePaise!)
        : '',
  );
  late final TextEditingController _fees = TextEditingController(
    text: widget.existing != null && widget.existing!.feesPaise > 0
        ? _formatPaiseForInput(widget.existing!.feesPaise)
        : '',
  );
  late DateTime _firstDue = widget.existing?.firstDueOn ?? widget.now;
  late String? _methodId = widget.existing?.methodId;
  bool _saving = false;
  String? _error;

  List<({String id, String label})> get _methods => [
    for (final c in widget.cards) (id: c.id, label: c.label),
    for (final a in widget.accounts) (id: a.id, label: a.label),
  ];

  @override
  void dispose() {
    _name.dispose();
    _instalment.dispose();
    _count.dispose();
    _price.dispose();
    _fees.dispose();
    super.dispose();
  }

  Future<void> _pickFirstDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstDue,
      firstDate: DateTime(widget.now.year - 5),
      lastDate: DateTime(widget.now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _firstDue = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _name.text.trim();
    final instPaise = _parseRupeesToPaise(_instalment.text) ?? 0;
    final count = int.tryParse(_count.text.trim()) ?? 0;
    final priceText = _price.text.trim();
    final pricePaise = priceText.isEmpty
        ? null
        : (_parseRupeesToPaise(priceText) ?? -1);
    final feesText = _fees.text.trim();
    final feesPaise = feesText.isEmpty
        ? 0
        : (_parseRupeesToPaise(feesText) ?? -1);

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        Emi(
          id:
              widget.existing?.id ??
              'emi-${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          instalmentPaise: instPaise,
          instalments: count,
          firstDueOn: _firstDue,
          methodId: _methodId,
          pricePaise: pricePaise,
          feesPaise: feesPaise,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            e.message?.toString() ?? 'Check the EMI details and try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save EMI. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final methods = _methods;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null ? 'Add EMI' : 'Edit EMI',
                    style: type.title,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(false),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Name (e.g. iPhone, Bike loan)',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _instalment,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_rupeeInputFormatter],
              decoration: const InputDecoration(
                labelText: 'Monthly instalment (₹)',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Number of instalments',
              ),
            ),
            const SizedBox(height: Space.tight),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('First due date'),
              subtitle: Text(shortDate(_firstDue)),
              trailing: TextButton(
                onPressed: _pickFirstDue,
                child: const Text('Change'),
              ),
            ),
            if (methods.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                initialValue: methods.any((m) => m.id == _methodId)
                    ? _methodId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Paid from (optional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Not selected'),
                  ),
                  for (final m in methods)
                    DropdownMenuItem<String?>(
                      value: m.id,
                      child: Text(m.label),
                    ),
                ],
                onChanged: (v) => setState(() => _methodId = v),
              ),
              const SizedBox(height: Space.item),
            ],
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_rupeeInputFormatter],
              decoration: const InputDecoration(
                labelText: 'Price or loan amount (₹, optional)',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _fees,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_rupeeInputFormatter],
              decoration: const InputDecoration(
                labelText: 'Processing fees & GST (₹, optional)',
                prefixText: '₹ ',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            const SizedBox(height: Space.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Save EMI'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
