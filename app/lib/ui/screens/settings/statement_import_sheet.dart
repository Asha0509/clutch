import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Opens the batch statement PDF import bottom sheet (Settings & Onboarding).
/// Always calls [ClutchRepository.closeStatements] when the sheet closes by any
/// path (Done button, Close icon, swipe-to-dismiss, or back button).
Future<void> showBatchStatementImportSheet(
  BuildContext context,
  WidgetRef ref, {
  bool autoStart = false,
}) async {
  final repo = ref.read(clutchRepositoryProvider);
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BatchStatementImportSheet(autoStart: autoStart),
    );
  } finally {
    await repo.closeStatements();
  }
}

class _BatchStatementImportSheet extends ConsumerStatefulWidget {
  const _BatchStatementImportSheet({this.autoStart = false});

  final bool autoStart;

  @override
  ConsumerState<_BatchStatementImportSheet> createState() =>
      _BatchStatementImportSheetState();
}

class _BatchStatementImportSheetState
    extends ConsumerState<_BatchStatementImportSheet> {
  List<StatementImport>? _batch;
  late bool _loading = widget.autoStart;
  bool _answering = false;
  String? _error;
  final Map<String, TextEditingController> _pwControllers = {};
  final Set<String> _wrongPasswords = {};

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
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

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final cardNames = {for (final c in cards) c.id: c.label};
    final colors = context.colors;
    final type = context.type;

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
                  onPressed: () => Navigator.of(context).maybePop(),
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
                  'Reading statements… This can take a moment for a full year.',
                  style: type.caption,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Space.lg),
            ] else if (_batch == null) ...[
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
            ] else ...[
              if (_error != null) ...[
                const SizedBox(height: Space.tight),
                Text(
                  _error!,
                  style: type.caption.copyWith(color: colors.negative),
                ),
              ],
              const SizedBox(height: Space.tight),
              for (var i = 0; i < _batch!.length; i++) ...[
                if (i > 0) const Divider(),
                _buildStatementRow(_batch![i], cards, cardNames, colors, type),
              ],
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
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
    Map<String, String> cardNames,
    ClutchColors colors,
    ClutchType type,
  ) {
    final title = 'Statement ${item.number}';

    if (item.problem == null) {
      final cardName = item.cardId != null
          ? (cardNames[item.cardId!] ?? item.cardId!)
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
                    cardName != null ? '$cardName · $countLabel' : countLabel,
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
              "Couldn't read this file",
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
              wrong ? "That password didn't open it" : 'Needs its password',
              style: type.caption.copyWith(
                color: wrong ? colors.negative : colors.inkSecondary,
              ),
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
          Text('Which card is this for?', style: type.caption),
          const SizedBox(height: Space.tight),
          if (cards.isEmpty)
            Text('Add a card first in the Cards tab.', style: type.caption)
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
              ],
            ),
        ],
      ),
    );
  }
}
