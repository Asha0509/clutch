import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import 'add_account_sheet.dart';
import 'add_card_screen.dart';

/// Wallet screen: lists the user's credit cards (with default marker and RuPay
/// UPI status) and bank accounts, plus Add card / Add account actions.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  void _push(BuildContext context, String location) {
    if (onNavigate != null) {
      onNavigate!(location);
      return;
    }
    context.push(location);
  }

  Future<void> _openAddCard(BuildContext context) async {
    await Navigator.of(
      context,
    ).push<UserCard>(MaterialPageRoute(builder: (_) => const AddCardScreen()));
  }

  Future<void> _openAddAccount(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(clutchRepositoryProvider);
    await showAddAccountSheet(context, onSave: repo.saveAccount);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(cardsProvider);
    final accountsAsync = ref.watch(accountsProvider);
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.tight),
            child: TextButton(
              onPressed: () => _openAddCard(context),
              child: const Text('Add card'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Credit cards', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          cardsAsync.when(
            loading: () => const _WalletSkeleton(),
            error: (_, _) => Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Could not load your cards.', style: type.body),
                  const SizedBox(height: Space.tight),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(cardsProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            data: (cards) {
              if (cards.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add the cards you hold so Clutch can compare rewards and track milestones.',
                        style: type.body.copyWith(color: colors.inkSecondary),
                      ),
                      const SizedBox(height: Space.md),
                      FilledButton(
                        onPressed: () => _openAddCard(context),
                        child: const Text('Add your first card'),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  const Divider(),
                  for (final card in cards) ...[
                    _CardRow(
                      card: card,
                      onTap: () => _push(context, Routes.card(card.id)),
                    ),
                    const Divider(),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Row(
              children: [
                Expanded(child: Text('Bank accounts', style: type.section)),
                TextButton(
                  onPressed: () => _openAddAccount(context, ref),
                  child: const Text('Add account'),
                ),
              ],
            ),
          ),
          accountsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text('Could not load bank accounts.', style: type.caption),
            ),
            data: (accounts) {
              if (accounts.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.screen,
                    vertical: Space.tight,
                  ),
                  child: Text(
                    'No bank accounts added yet. Add one to compare UPI and debit card payments.',
                    style: type.caption,
                  ),
                );
              }
              return Column(
                children: [
                  const Divider(),
                  for (final account in accounts) ...[
                    ListTile(
                      leading: Container(
                        width: Space.accentBar,
                        height: Space.lg,
                        decoration: BoxDecoration(
                          color: BankAccents.of(account.bank),
                          borderRadius: BorderRadius.circular(Radii.full),
                        ),
                      ),
                      title: Text(account.label),
                      subtitle: Text(_accountCapabilities(account)),
                      trailing: account.isDefault
                          ? Text('Default', style: type.micro)
                          : null,
                    ),
                    const Divider(),
                  ],
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 2,
        onSelect: onNavigate == null
            ? null
            : (index) {
                const routes = [
                  Routes.home,
                  Routes.offers,
                  Routes.wallet,
                  Routes.insights,
                ];
                onNavigate!(routes[index]);
              },
      ),
    );
  }

  String _accountCapabilities(BankAccount account) {
    final parts = <String>[
      if (account.upiEnabled) 'UPI',
      if (account.hasDebitCard) 'Debit card',
      'Net banking',
    ];
    return parts.join(' · ');
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({required this.card, required this.onTap});

  final UserCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final meta = <String>[
      'Due day ${card.dueDay}',
      if (card.network == CardNetwork.rupay && card.upiLinked) 'UPI linked',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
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
                width: Space.accentBar,
                height: Space.lg,
                decoration: BoxDecoration(
                  color: BankAccents.of(card.bank),
                  borderRadius: BorderRadius.circular(Radii.full),
                ),
              ),
              const SizedBox(width: Space.item),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: card.label,
                        style: type.bodyStrong,
                        children: [
                          TextSpan(
                            text: ' · ${card.last4}',
                            style: type.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(meta, style: type.caption),
                  ],
                ),
              ),
              if (card.isDefault) ...[
                Text('Default', style: type.micro.copyWith(color: colors.ink)),
                const SizedBox(width: Space.tight),
              ],
              Icon(
                ClutchIcons.chevronRight,
                size: Space.screen,
                color: colors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletSkeleton extends StatelessWidget {
  const _WalletSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            Container(
              height: Space.touch,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(Radii.xs),
              ),
            ),
            const SizedBox(height: Space.item),
          ],
        ],
      ),
    );
  }
}
