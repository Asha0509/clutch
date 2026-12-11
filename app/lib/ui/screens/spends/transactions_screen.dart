import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import '../wallet/detected_methods_sheet.dart';

/// SPEC §5 Transactions screen:
/// Search & filter by card, category, date and amount ([TransactionQuery]),
/// edit category, mark as personal/excluded, note, split ([splitTransaction]),
/// delete ([deleteTransaction]), and manual add ([addTransaction]).
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.initialCategory});

  final SpendCategory? initialCategory;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String? _selectedMethodId;
  late SpendCategory? _selectedCategory = widget.initialCategory;
  DateTimeRange? _dateRange;
  int? _minPaise;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  TransactionQuery _currentQuery() {
    final q = _searchController.text.trim();
    final range = _dateRange;
    return TransactionQuery(
      methodIds: _selectedMethodId == null ? const [] : [_selectedMethodId!],
      categories: _selectedCategory == null ? const [] : [_selectedCategory!],
      from: range == null
          ? null
          : DateTime(range.start.year, range.start.month, range.start.day),
      to: range == null
          ? null
          : DateTime(range.end.year, range.end.month, range.end.day + 1),
      minPaise: _minPaise,
      text: q.isEmpty ? null : q,
    );
  }

  Future<void> _pickDateRange() async {
    final now = ref.read(clockProvider)();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (picked == null || !mounted) return;
    setState(() => _dateRange = picked);
  }

  Future<void> _openEditSheet(
    Transaction tx, {
    List<Transaction> allTransactions = const [],
  }) async {
    final repo = ref.read(clutchRepositoryProvider);
    final monthStart = DateTime(tx.at.year, tx.at.month);
    final monthEnd = DateTime(tx.at.year, tx.at.month + 1);
    final provider = spendsProvider((from: monthStart, to: monthEnd));
    final sub = ref.listenManual(provider, (_, _) {});
    SpendsSummary? summary;
    try {
      summary = await ref.read(provider.future);
    } catch (_) {
      summary = null;
    } finally {
      sub.close();
    }
    Transaction? refundedPurchase;
    if (tx.refundOfId != null) {
      refundedPurchase = allTransactions
          .where((t) => t.id == tx.refundOfId)
          .firstOrNull;
      if (refundedPurchase == null) {
        try {
          final all = await repo
              .watchTransactions(const TransactionQuery())
              .first;
          refundedPurchase = all
              .where((t) => t.id == tx.refundOfId)
              .firstOrNull;
        } catch (_) {
          refundedPurchase = null;
        }
      }
    }
    if (!mounted) return;
    final initiallyFixed =
        summary?.fixedMerchants.any((m) => m.merchant == tx.merchant) ?? false;
    final linkedPurchase = refundedPurchase;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _EditTransactionSheet(
        transaction: tx,
        initiallyFixed: initiallyFixed,
        refundedPurchase: linkedPurchase,
        onOpenRefunded: linkedPurchase == null
            ? null
            : () {
                Navigator.of(sheetCtx).pop();
                _openEditSheet(
                  linkedPurchase,
                  allTransactions: allTransactions,
                );
              },
        onUpdate: repo.updateTransaction,
        onSetTag: (tag) => repo.setTransactionTag(tx.id, tag),
        onSetFixed: (fixed) => repo.setFixedSpend(tx.merchant, fixed),
        onSplit: (parts) => repo.splitTransaction(tx.id, parts),
        onDelete: () => repo.deleteTransaction(tx.id),
      ),
    );
  }

  Future<void> _openAddSheet(
    List<UserCard> cards,
    List<BankAccount> accounts,
  ) async {
    final repo = ref.read(clutchRepositoryProvider);
    final now = ref.read(clockProvider)();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AddTransactionSheet(
        cards: cards,
        accounts: accounts,
        now: now,
        onAdd: repo.addTransaction,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final repo = ref.watch(clutchRepositoryProvider);
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.watch(accountsProvider).value ?? const <BankAccount>[];
    final detected =
        ref.watch(detectedMethodsProvider).value ?? const <DetectedMethod>[];
    final paymentQuestions =
        ref.watch(paymentQuestionsProvider).value ?? const <PaymentQuestion>[];
    final cardNames = {for (final c in cards) c.id: c.label};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          TextButton(
            onPressed: () => _openAddSheet(cards, accounts),
            child: const Text('Add'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.item,
            ),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search merchant, card or note',
                prefixIcon: Icon(ClutchIcons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All cards'),
                  selected: _selectedMethodId == null,
                  onSelected: (_) => setState(() => _selectedMethodId = null),
                ),
                const SizedBox(width: Space.tight),
                for (final card in cards) ...[
                  FilterChip(
                    label: Text(card.name),
                    selected: _selectedMethodId == card.id,
                    onSelected: (_) => setState(
                      () => _selectedMethodId = _selectedMethodId == card.id
                          ? null
                          : card.id,
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                ],
                FilterChip(
                  label: Text(
                    _dateRange == null
                        ? 'Date'
                        : '${shortDate(_dateRange!.start)}–${shortDate(_dateRange!.end)}',
                  ),
                  selected: _dateRange != null,
                  onSelected: (_) {
                    if (_dateRange != null) {
                      setState(() => _dateRange = null);
                    } else {
                      _pickDateRange();
                    }
                  },
                ),
                const SizedBox(width: Space.tight),
                FilterChip(
                  label: const Text('₹1,000+'),
                  selected: _minPaise != null,
                  onSelected: (_) => setState(
                    () => _minPaise = _minPaise == null ? rupees(1000) : null,
                  ),
                ),
                const SizedBox(width: Space.tight),
                for (final cat in SpendCategory.values) ...[
                  FilterChip(
                    label: Text(_categoryLabel(cat)),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(
                      () => _selectedCategory = _selectedCategory == cat
                          ? null
                          : cat,
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.item),
          const Divider(),
          Expanded(
            child: StreamBuilder<List<Transaction>>(
              stream: repo.watchTransactions(_currentQuery()),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? const <Transaction>[];
                if (items.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(Space.screen),
                    children: [
                      Text('No matching transactions', style: type.bodyStrong),
                      const SizedBox(height: Space.tight),
                      Text(
                        'Try clearing a filter, or tap Add to record a payment manually.',
                        style: type.body.copyWith(color: colors.inkSecondary),
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final tx = items[index];
                    final methodLabel =
                        tx.methodLabel ?? cardNames[tx.methodId] ?? tx.methodId;
                    final notAdded = methodLabel.endsWith('(not added)');
                    final meta = [
                      _categoryLabel(tx.category),
                      methodLabel,
                      shortDate(tx.at),
                      if (tx.excluded) 'Excluded',
                    ].join(' · ');
                    final matchingQuestion = tx.needsCheck
                        ? paymentQuestions
                              .where((q) => q.transactionIds.contains(tx.id))
                              .firstOrNull
                        : null;
                    return InkWell(
                      onTap: () {
                        if (matchingQuestion != null) {
                          showPaymentQuestionsSheet(
                            context,
                            focusQuestionId: matchingQuestion.id,
                          );
                        } else {
                          _openEditSheet(tx, allTransactions: items);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                          vertical: Space.item,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: Space.tight,
                                    runSpacing: Space.xxs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        tx.merchant,
                                        style: type.bodyStrong.copyWith(
                                          color: tx.excluded
                                              ? colors.inkSecondary
                                              : colors.ink,
                                        ),
                                      ),
                                      if (tx.needsCheck)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Space.xs,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.warning.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              Radii.xs,
                                            ),
                                          ),
                                          child: Text(
                                            'Needs a check',
                                            style: type.micro.copyWith(
                                              color: colors.warning,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: Space.xxs),
                                  Text(meta, style: type.caption),
                                  if (notAdded) ...[
                                    const SizedBox(height: Space.xs),
                                    ActionChip(
                                      label: const Text('Add card'),
                                      onPressed: () {
                                        final match = detected
                                            .where(
                                              (d) =>
                                                  tx.last4 != null &&
                                                  d.last4 == tx.last4,
                                            )
                                            .firstOrNull;
                                        if (match != null) {
                                          openAddForDetectedMethod(
                                            context,
                                            repo,
                                            match,
                                          );
                                        } else {
                                          showDetectedMethodsSheet(context);
                                        }
                                      },
                                    ),
                                  ],
                                  if (tx.note != null &&
                                      tx.note!.isNotEmpty) ...[
                                    const SizedBox(height: Space.xxs),
                                    Text(tx.note!, style: type.micro),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: Space.md),
                            Money(
                              tx.direction == TxnDirection.spend
                                  ? tx.amountPaise
                                  : -tx.amountPaise,
                              role: MoneyRole.bodyStrong,
                              tone: tx.direction == TxnDirection.spend
                                  ? MoneyTone.neutral
                                  : MoneyTone.positive,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EditTransactionSheet extends StatefulWidget {
  const _EditTransactionSheet({
    required this.transaction,
    required this.initiallyFixed,
    required this.onUpdate,
    required this.onSetTag,
    required this.onSetFixed,
    required this.onSplit,
    required this.onDelete,
    this.refundedPurchase,
    this.onOpenRefunded,
  });

  final Transaction transaction;
  final bool initiallyFixed;
  final Transaction? refundedPurchase;
  final VoidCallback? onOpenRefunded;
  final Future<void> Function(Transaction t) onUpdate;
  final Future<void> Function(SpendTag tag) onSetTag;
  final Future<void> Function(bool fixed) onSetFixed;
  final Future<void> Function(List<int> partsPaise) onSplit;
  final Future<void> Function() onDelete;

  @override
  State<_EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<_EditTransactionSheet> {
  late SpendCategory _category = widget.transaction.category;
  late SpendTag _tag = widget.transaction.tag;
  late bool _fixed = widget.initiallyFixed;
  late bool _excluded = widget.transaction.excluded;
  late final TextEditingController _note = TextEditingController(
    text: widget.transaction.note ?? '',
  );
  final TextEditingController _splitController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    _splitController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final t = widget.transaction;
    await widget.onUpdate(
      Transaction(
        id: t.id,
        at: t.at,
        amountPaise: t.amountPaise,
        merchant: t.merchant,
        category: _category,
        methodId: t.methodId,
        direction: t.direction,
        source: t.source,
        rawMerchant: t.rawMerchant,
        mcc: t.mcc,
        last4: t.last4,
        refNo: t.refNo,
        excluded: _excluded,
        splitOfId: t.splitOfId,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        rewardsPaise: t.rewardsPaise,
        savedPaise: t.savedPaise,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _split() async {
    final rawParts = _splitController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final partsPaise = <int>[];
    for (final raw in rawParts) {
      final parsed = double.tryParse(raw);
      if (parsed == null || parsed <= 0) {
        setState(
          () =>
              _error = 'Enter comma-separated rupee amounts, e.g. 600, 400.50.',
        );
        return;
      }
      partsPaise.add((parsed * 100).round());
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSplit(partsPaise);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            e.message?.toString() ??
            'Split amounts must add up to ${formatRupees(widget.transaction.amountPaise)}.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final t = widget.transaction;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(t.merchant, style: type.title)),
                Money(t.amountPaise, role: MoneyRole.bodyStrong),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            if (t.refundOfId != null) ...[
              const SizedBox(height: Space.tight),
              InkWell(
                onTap: widget.onOpenRefunded,
                borderRadius: BorderRadius.circular(Radii.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.refundedPurchase != null
                              ? 'Refund for: ${widget.refundedPurchase!.merchant} · ${formatRupees(widget.refundedPurchase!.amountPaise)} · ${shortDate(widget.refundedPurchase!.at)}'
                              : 'Refund for: ${t.refundOfId}',
                          style: type.caption.copyWith(
                            color: widget.onOpenRefunded != null
                                ? colors.primary
                                : colors.inkSecondary,
                          ),
                        ),
                      ),
                      if (widget.onOpenRefunded != null)
                        Icon(
                          ClutchIcons.chevronRight,
                          size: Space.md,
                          color: colors.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: Space.item),
            DropdownButtonFormField<SpendCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Category (teaches Clutch for this merchant)',
              ),
              items: [
                for (final c in SpendCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Text(c.name[0].toUpperCase() + c.name.substring(1)),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: Space.item),
            Text('Tag', style: type.caption),
            const SizedBox(height: Space.xs),
            SegmentedButton<SpendTag>(
              segments: const [
                ButtonSegment(
                  value: SpendTag.personal,
                  label: Text('Personal'),
                ),
                ButtonSegment(value: SpendTag.work, label: Text('Work')),
                ButtonSegment(value: SpendTag.savings, label: Text('Savings')),
              ],
              selected: {_tag},
              onSelectionChanged: (s) async {
                final next = s.first;
                setState(() => _tag = next);
                await widget.onSetTag(next);
              },
            ),
            const SizedBox(height: Space.tight),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fixed every month'),
              subtitle: const Text(
                'Applies to every payment to this merchant.',
              ),
              value: _fixed,
              onChanged: (v) async {
                setState(() => _fixed = v);
                await widget.onSetFixed(v);
              },
            ),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
            const SizedBox(height: Space.tight),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mark as personal / exclude from totals'),
              value: _excluded,
              onChanged: (v) => setState(() => _excluded = v),
            ),
            const Divider(),
            const SizedBox(height: Space.tight),
            Text('Split transaction', style: type.section),
            const SizedBox(height: Space.xs),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _splitController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. 600, 400 (in ₹)',
                    ),
                  ),
                ),
                const SizedBox(width: Space.tight),
                OutlinedButton(
                  onPressed: _saving ? null : _split,
                  child: const Text('Split'),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            const SizedBox(height: Space.md),
            Row(
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete transaction?'),
                              content: Text(
                                'Remove ${t.merchant} (${formatRupees(t.amountPaise)}) from your history?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (ok != true || !context.mounted) return;
                          await widget.onDelete();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                  style: TextButton.styleFrom(foregroundColor: colors.negative),
                  child: const Text('Delete'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Save changes'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTransactionSheet extends StatefulWidget {
  const _AddTransactionSheet({
    required this.cards,
    required this.accounts,
    required this.now,
    required this.onAdd,
  });

  final List<UserCard> cards;
  final List<BankAccount> accounts;
  final DateTime now;
  final Future<void> Function(Transaction t) onAdd;

  @override
  State<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<_AddTransactionSheet> {
  final _merchant = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  SpendCategory _category = SpendCategory.dining;
  TxnDirection _direction = TxnDirection.spend;
  late DateTime _at = widget.now;
  late String _methodId = _methodOptions.isEmpty
      ? 'manual'
      : _methodOptions.first.id;
  bool _saving = false;
  String? _error;

  List<({String id, String label})> get _methodOptions => [
    for (final c in widget.cards) (id: c.id, label: c.label),
    for (final a in widget.accounts) ...[
      if (a.upiEnabled) (id: '${a.id}:upi', label: '${a.label} · UPI'),
      if (a.hasDebitCard)
        (id: '${a.id}:debit', label: '${a.label} · debit card'),
      (id: '${a.id}:netbanking', label: '${a.label} · net banking'),
    ],
  ];

  @override
  void dispose() {
    _merchant.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(widget.now.year - 3),
      lastDate: widget.now,
    );
    if (picked != null && mounted) {
      setState(
        () => _at = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _at.hour,
          _at.minute,
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _merchant.text.trim();
    final amt = double.tryParse(_amount.text.trim());
    if (name.isEmpty || amt == null || amt <= 0) {
      setState(() => _error = 'Enter a merchant name and amount in rupees.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onAdd(
        Transaction(
          id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
          at: _at,
          amountPaise: (amt * 100).round(),
          merchant: name,
          category: _category,
          methodId: _methodId,
          direction: _direction,
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save transaction. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final methods = _methodOptions;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Add transaction', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.item),
            SegmentedButton<TxnDirection>(
              segments: const [
                ButtonSegment(value: TxnDirection.spend, label: Text('Spend')),
                ButtonSegment(
                  value: TxnDirection.refund,
                  label: Text('Refund'),
                ),
              ],
              selected: {_direction},
              onSelectionChanged: (s) => setState(() => _direction = s.first),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _merchant,
              decoration: const InputDecoration(labelText: 'Merchant'),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount (₹)'),
            ),
            const SizedBox(height: Space.tight),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(shortDate(_at)),
              trailing: TextButton(
                onPressed: _pickDate,
                child: const Text('Change'),
              ),
            ),
            DropdownButtonFormField<SpendCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in SpendCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Text(c.name[0].toUpperCase() + c.name.substring(1)),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            if (methods.isNotEmpty) ...[
              const SizedBox(height: Space.item),
              DropdownButtonFormField<String>(
                initialValue: methods.any((m) => m.id == _methodId)
                    ? _methodId
                    : methods.first.id,
                decoration: const InputDecoration(labelText: 'Paid with'),
                items: [
                  for (final m in methods)
                    DropdownMenuItem(value: m.id, child: Text(m.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _methodId = v);
                },
              ),
            ],
            const SizedBox(height: Space.item),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: context.colors.negative),
              ),
            ],
            const SizedBox(height: Space.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Save transaction'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
