import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import '../spends/transactions_screen.dart';

/// Opens the batch statement PDF import bottom sheet (Settings & Onboarding).
/// Always calls [ClutchRepository.closeStatements] when the sheet closes by any
/// path (Done button, View payments, Close icon, swipe-to-dismiss, or back).
Future<void> showBatchStatementImportSheet(
  BuildContext context,
  WidgetRef ref, {
  bool autoStart = false,
  bool fromGmail = false,
}) async {
  final repo = ref.read(clutchRepositoryProvider);
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BatchStatementImportSheet(
        autoStart: autoStart,
        fromGmail: fromGmail,
      ),
    );
  } finally {
    await repo.closeStatements();
  }
}

class _BatchStatementImportSheet extends ConsumerStatefulWidget {
  const _BatchStatementImportSheet({
    this.autoStart = false,
    this.fromGmail = false,
  });

  final bool autoStart;
  final bool fromGmail;

  @override
  ConsumerState<_BatchStatementImportSheet> createState() =>
      _BatchStatementImportSheetState();
}

class _BatchStatementImportSheetState
    extends ConsumerState<_BatchStatementImportSheet> {
  List<StatementImport>? _batch;
  late bool _loading = widget.autoStart || widget.fromGmail;
  late bool _loadingFromGmail = widget.fromGmail;
  bool _emptyGmailResult = false;
  bool _answering = false;
  String? _error;
  final Map<String, TextEditingController> _pwControllers = {};
  final Set<String> _wrongPasswords = {};

  @override
  void initState() {
    super.initState();
    if (widget.fromGmail) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _findInGmail(fromAutoStart: true);
      });
    } else if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pick(fromAutoStart: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _pwControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String id) =>
      _pwControllers.putIfAbsent(id, TextEditingController.new);

  Future<void> _pick({bool fromAutoStart = false}) async {
    if (!fromAutoStart && _loading) return;
    setState(() {
      _loading = true;
      _loadingFromGmail = false;
      _emptyGmailResult = false;
      _error = null;
    });
    try {
      final batch = await ref.read(clutchRepositoryProvider).pickStatements();
      if (!mounted) return;
      if (batch.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _loading = false;
        _batch = batch;
        _wrongPasswords.clear();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = "Couldn't read these files";
      });
    }
  }

  Future<void> _findInGmail({bool fromAutoStart = false}) async {
    if (!fromAutoStart && _loading) return;
    setState(() {
      _loading = true;
      _loadingFromGmail = true;
      _emptyGmailResult = false;
      _error = null;
    });
    try {
      final batch = await ref
          .read(clutchRepositoryProvider)
          .findMailStatements();
      if (!mounted) return;
      if (batch.isEmpty) {
        setState(() {
          _loading = false;
          _loadingFromGmail = false;
          _emptyGmailResult = true;
        });
        return;
      }
      setState(() {
        _loading = false;
        _loadingFromGmail = false;
        _batch = batch;
        _wrongPasswords.clear();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingFromGmail = false;
        _error = "Couldn't read these files";
      });
    }
  }

  Future<void> _answerPassword(String id) async {
    if (_answering) return;
    final pw = _controllerFor(id).text.trim();
    if (pw.isEmpty) return;
    setState(() {
      _answering = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(clutchRepositoryProvider)
          .answerStatement(id, password: pw);
      if (!mounted) return;
      final stillNeedsPassword = updated.any(
        (s) => s.id == id && s.problem == StatementProblem.password,
      );
      setState(() {
        _answering = false;
        _batch = updated;
        if (stillNeedsPassword) {
          _wrongPasswords.add(id);
        } else {
          _wrongPasswords.remove(id);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _answering = false;
        _error = "Couldn't read these files";
      });
    }
  }

  Future<void> _answerCard(String id, String cardId) async {
    if (_answering) return;
    setState(() {
      _answering = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(clutchRepositoryProvider)
          .answerStatement(id, cardId: cardId);
      if (!mounted) return;
      setState(() {
        _answering = false;
        _batch = updated;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _answering = false;
        _error = "Couldn't read these files";
      });
    }
  }

  Future<void> _answerAccount(String id, String accountId) async {
    if (_answering) return;
    setState(() {
      _answering = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(clutchRepositoryProvider)
          .answerStatementAccount(id, accountId);
      if (!mounted) return;
      setState(() {
        _answering = false;
        _batch = updated;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _answering = false;
        _error = "Couldn't read these files";
      });
    }
  }

  void _viewPayments() {
    final router = GoRouter.maybeOf(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    if (router != null) {
      router.push(Routes.transactions);
    } else {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const TransactionsScreen()),
      );
    }
  }

  String? _batchSummary(List<StatementImport> batch) {
    final readCount = batch.where((s) => s.problem == null).length;
    if (readCount == 0) return null;
    final totalAdded = batch.fold<int>(0, (sum, s) => sum + s.added);
    if (totalAdded > 0) {
      return '$readCount ${readCount == 1 ? 'statement' : 'statements'} read · '
          '$totalAdded new ${totalAdded == 1 ? 'payment' : 'payments'}';
    }
    if (batch.every((s) => s.problem == null)) {
      return 'Nothing new: these payments were already in Clutch';
    }
    return '$readCount ${readCount == 1 ? 'statement' : 'statements'} read · nothing new';
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.watch(accountsProvider).value ?? const <BankAccount>[];
    final gmailConnected =
        ref.watch(dataSourcesProvider).value?.gmailConnected ?? false;
    final cardNames = {for (final c in cards) c.id: c.label};
    final accountNames = {for (final a in accounts) a.id: a.label};
    final colors = context.colors;
    final type = context.type;
    final batch = _batch;
    final summary = batch == null ? null : _batchSummary(batch);
    final totalAdded = batch?.fold<int>(0, (sum, s) => sum + s.added) ?? 0;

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
                  child: Text('Import statement PDFs', style: type.title),
                ),
                IconButton(
                  onPressed: _loading || _answering
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            if (widget.autoStart) ...[
              Text('Shared from another app', style: type.caption),
              const SizedBox(height: Space.xs),
            ],
            if (_loading) ...[
              const SizedBox(height: Space.lg),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: Space.md),
              Center(
                child: Text(
                  _loadingFromGmail
                      ? 'Looking for statements in your Gmail…'
                      : 'Reading your statement…',
                  style: type.bodyStrong,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Space.xs),
              Center(
                child: Text(
                  _loadingFromGmail
                      ? 'This can take a minute — Clutch checks up to 24 statement PDFs from the last 12 months.'
                      : 'This can take a moment for a full year.',
                  style: type.caption,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Space.lg),
            ] else if (_emptyGmailResult) ...[
              const SizedBox(height: Space.md),
              Text(
                'No statement emails found in the last 12 months.',
                style: type.body,
              ),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ] else if (batch == null) ...[
              Text(
                'Pick up to a year of bank statement PDFs at once. Saved passwords are tried automatically — we only ask about files that need help.',
                style: type.caption,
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
                  onPressed: _pick,
                  child: const Text('Choose statement PDFs'),
                ),
              ),
              if (gmailConnected) ...[
                const SizedBox(height: Space.tight),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _findInGmail,
                    child: const Text('Find statements in Gmail'),
                  ),
                ),
              ],
            ] else ...[
              if (_answering) ...[
                const SizedBox(height: Space.tight),
                const LinearProgressIndicator(),
                const SizedBox(height: Space.xs),
                Text('Reading your statement…', style: type.caption),
              ],
              if (summary != null) ...[
                const SizedBox(height: Space.tight),
                Text(
                  summary,
                  style: type.bodyStrong.copyWith(
                    color: totalAdded > 0 ? colors.positive : colors.ink,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: Space.tight),
                Text(
                  _error!,
                  style: type.caption.copyWith(color: colors.negative),
                ),
              ],
              const SizedBox(height: Space.tight),
              for (var i = 0; i < batch.length; i++) ...[
                if (i > 0) const Divider(),
                _buildStatementRow(
                  batch[i],
                  cards,
                  accounts,
                  cardNames,
                  accountNames,
                  colors,
                  type,
                ),
              ],
              const SizedBox(height: Space.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _answering ? null : _viewPayments,
                      child: const Text('View payments'),
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                  Expanded(
                    child: FilledButton(
                      onPressed: _answering
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatementRow(
    StatementImport item,
    List<UserCard> cards,
    List<BankAccount> accounts,
    Map<String, String> cardNames,
    Map<String, String> accountNames,
    ClutchColors colors,
    ClutchType type,
  ) {
    final title = 'Statement ${item.number}';

    if (item.problem == null) {
      final targetName = item.cardId != null
          ? (cardNames[item.cardId!] ?? item.cardId!)
          : item.accountId != null
          ? (accountNames[item.accountId!] ?? item.accountId!)
          : null;
      final countLabel = item.added > 0
          ? '${item.added} new ${item.added == 1 ? 'payment' : 'payments'}'
          : 'Nothing new';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.item),
        child: Row(
          children: [
            Icon(
              ClutchIcons.checkCircle,
              size: Space.md,
              color: colors.positive,
            ),
            const SizedBox(width: Space.tight),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: type.bodyStrong),
                  Text(
                    targetName != null
                        ? '$targetName · $countLabel'
                        : countLabel,
                    style: type.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (item.problem == StatementProblem.unreadable) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: type.bodyStrong),
            const SizedBox(height: Space.xxs),
            Text(
              "Couldn't read this file. Settings → Share debug report helps us fix it.",
              style: type.caption.copyWith(color: colors.negative),
            ),
          ],
        ),
      );
    }

    if (item.problem == StatementProblem.password) {
      final wrong = _wrongPasswords.contains(item.id);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: type.bodyStrong),
            const SizedBox(height: Space.xxs),
            Text(
              wrong
                  ? "That password didn't open it"
                  : 'This PDF is locked: enter its password',
              style: type.caption.copyWith(
                color: wrong ? colors.negative : colors.inkSecondary,
              ),
            ),
            const SizedBox(height: Space.xxs),
            Text(
              "The password is usually in the bank's email.",
              style: type.micro,
            ),
            const SizedBox(height: Space.tight),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controllerFor(item.id),
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'PDF password',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: Space.tight),
                FilledButton.tonal(
                  onPressed: _answering ? null : () => _answerPassword(item.id),
                  child: const Text('Open'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // StatementProblem.whichCard
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type.bodyStrong),
          const SizedBox(height: Space.xxs),
          Text('Which card or account is this for?', style: type.caption),
          const SizedBox(height: Space.tight),
          if (cards.isEmpty && accounts.isEmpty)
            Text('Add the card or bank account first.', style: type.caption)
          else
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final card in cards)
                  ActionChip(
                    label: Text('${card.label} · ${card.last4}'),
                    onPressed: _answering
                        ? null
                        : () => _answerCard(item.id, card.id),
                  ),
                for (final account in accounts)
                  ActionChip(
                    label: Text(
                      account.accountLast4 != null &&
                              account.accountLast4!.isNotEmpty
                          ? '${account.label} · ${account.accountLast4}'
                          : account.label,
                    ),
                    onPressed: _answering
                        ? null
                        : () => _answerAccount(item.id, account.id),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
