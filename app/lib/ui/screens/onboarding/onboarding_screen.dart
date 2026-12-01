import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import '../wallet/add_account_sheet.dart';
import '../wallet/add_card_screen.dart';

/// Calm 3-step onboarding: privacy promise, add first card, add bank account.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, this.onFinish});

  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Welcome to Clutch')),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          Text(
            'Know which card saves the most before you pay.',
            style: type.title,
          ),
          const SizedBox(height: Space.tight),
          Text(
            'No bank logins, no full card numbers, no CVV or PIN. Only the card names you choose.',
            style: type.body.copyWith(color: colors.inkSecondary),
          ),
          const SizedBox(height: Space.lg),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('1. Add your credit cards'),
            subtitle: Text(
              cards.isEmpty ? 'Not added yet' : '${cards.length} added',
            ),
            trailing: const Icon(ClutchIcons.chevronRight),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AddCardScreen()),
            ),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('2. Add a bank account'),
            subtitle: Text(
              accounts.isEmpty
                  ? 'Optional · for UPI and debit comparisons'
                  : '${accounts.length} added',
            ),
            trailing: const Icon(ClutchIcons.chevronRight),
            onTap: () => showAddAccountSheet(
              context,
              onSave: ref.read(clutchRepositoryProvider).saveAccount,
            ),
          ),
          const Divider(),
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
          child: FilledButton(
            onPressed: () {
              if (onFinish != null) {
                onFinish!();
              } else {
                context.go(Routes.home);
              }
            },
            child: const Text('Continue to Home'),
          ),
        ),
      ),
    );
  }
}
