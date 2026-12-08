import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import 'add_account_sheet.dart';
import 'add_card_screen.dart';

/// Opens the "We found these in your SMS" bottom sheet (used by Cards tab
/// and Transactions "(not added)" chips).
Future<void> showDetectedMethodsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _DetectedMethodsSheet(),
  );
}

/// Opens the appropriate Add flow for a single [DetectedMethod].
Future<void> openAddForDetectedMethod(
  BuildContext context,
  ClutchRepository repo,
  DetectedMethod method,
) async {
  if (method.kind == DetectedKind.card) {
    await Navigator.of(context).push<UserCard>(
      MaterialPageRoute(
        builder: (_) => AddCardScreen(
          initialBank: method.bank,
          initialLast4: method.last4,
          initialBillingDay: method.billingDay,
          initialDueDay: method.dueDay,
          catalogueOptions: method.catalogueMatches,
        ),
      ),
    );
  } else {
    await showAddAccountSheet(
      context,
      onSave: repo.saveAccount,
      initialBank: method.bank,
      initialAccountLast4: method.last4,
    );
  }
}

/// Reusable inline list of [DetectedMethod]s for Onboarding and the sheet.
class DetectedMethodsList extends ConsumerWidget {
  const DetectedMethodsList({super.key, required this.methods, this.onSkip});

  final List<DetectedMethod> methods;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(clutchRepositoryProvider);
    final colors = context.colors;
    final type = context.type;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final m in methods) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${m.bank} ${m.kind == DetectedKind.card ? 'card' : 'account'} ••${m.last4}',
                  style: type.bodyStrong,
                ),
                const SizedBox(height: Space.xxs),
                Text(
                  '${m.transactionCount} ${m.transactionCount == 1 ? 'payment' : 'payments'} · ${formatRupees(m.spendPaise)}',
                  style: type.caption,
                ),
                const SizedBox(height: Space.tight),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () =>
                          openAddForDetectedMethod(context, repo, m),
                      child: const Text('Add'),
                    ),
                    const SizedBox(width: Space.tight),
                    TextButton(
                      onPressed: () => repo.dismissDetectedMethod(m.id),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.inkSecondary,
                      ),
                      child: const Text('Not mine'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
        ],
        if (onSkip != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: onSkip, child: const Text('Skip')),
          ),
      ],
    );
  }
}

class _DetectedMethodsSheet extends ConsumerWidget {
  const _DetectedMethodsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methods =
        ref.watch(detectedMethodsProvider).value ?? const <DetectedMethod>[];
    final type = context.type;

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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('We found these in your SMS', style: type.title),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Adding a card or account with the matching last 4 links its SMS transactions automatically.',
              style: type.caption,
            ),
            const SizedBox(height: Space.md),
            if (methods.isEmpty)
              Text('All caught up.', style: type.body)
            else
              DetectedMethodsList(methods: methods),
          ],
        ),
      ),
    );
  }
}
