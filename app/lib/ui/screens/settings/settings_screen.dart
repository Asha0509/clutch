import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Profile & settings screen: data freshness, pilot stats summary, privacy
/// statement, and "Delete all data".
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This removes your cards, bank accounts, recorded payments, and preferences from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(clutchRepositoryProvider).deleteAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All local data deleted.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoAsync = ref.watch(catalogueInfoProvider);
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Card rules & offers', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          const Divider(),
          ListTile(
            title: const Text('Catalogue version'),
            subtitle: infoAsync.when(
              loading: () => const Text('Checking…'),
              error: (_, _) => const Text('Unavailable'),
              data: (info) =>
                  Text('${info.version} · ${checkedAgo(info.fetchedAt, now)}'),
            ),
          ),
          const Divider(),
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Privacy', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text(
              'Clutch never moves money, and never asks for full card numbers, CVV, PIN, or bank logins. Your data stays on this device.',
              style: type.body.copyWith(color: colors.inkSecondary),
            ),
          ),
          const SizedBox(height: Space.section),
          const Divider(),
          ListTile(
            title: Text(
              'Delete all data',
              style: type.bodyStrong.copyWith(color: colors.negative),
            ),
            subtitle: const Text(
              'Remove cards, bank accounts, and payment history',
            ),
            onTap: () => _confirmDeleteAll(context, ref),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
