import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/clutch_nav_bar.dart';
import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import 'add_account_sheet.dart';
import 'add_card_screen.dart';
import 'detected_methods_sheet.dart';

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
    final detected =
        ref.watch(detectedMethodsProvider).value ?? const <DetectedMethod>[];
    final sources = ref.watch(dataSourcesProvider).value;
    final colors = context.colors;
    final type = context.type;
    final isLite = ref.watch(isLiteBuildProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cards'),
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
      body: RefreshIndicator(
        onRefresh: () async {
          HapticFeedback.lightImpact();
          ref.invalidate(cardsProvider);
          ref.invalidate(accountsProvider);
          ref.invalidate(detectedMethodsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
          children: [
            if (detected.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  0,
                  Space.screen,
                  Space.md,
                ),
                child: Material(
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.control),
                    side: BorderSide(
                      color: colors.hairline,
                      width: Space.hairline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(
                      'Found ${detected.length} more in your SMS',
                      style: type.bodyStrong,
                    ),
                    subtitle: const Text(
                      'Tap to add or dismiss cards and accounts seen in SMS',
                    ),
                    trailing: Icon(
                      ClutchIcons.chevronRight,
                      size: Space.screen,
                      color: colors.inkSecondary,
                    ),
                    onTap: () => showDetectedMethodsSheet(context),
                  ),
                ),
              ),
            ],
            if (cardsAsync.hasValue &&
                accountsAsync.hasValue &&
                (cardsAsync.value?.isEmpty ?? false) &&
                (accountsAsync.value?.isNotEmpty ?? false)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Debit cards & bank accounts',
                        style: type.section,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openAddAccount(context, ref),
                      child: const Text('Add account'),
                    ),
                  ],
                ),
              ),
              InsetGroup(
                children: [
                  for (final account in accountsAsync.value!)
                    _AccountRow(
                      account: account,
                      fallbackCapabilities: _accountCapabilities(account),
                      onTap: () {
                        final repo = ref.read(clutchRepositoryProvider);
                        showAddAccountSheet(
                          context,
                          initialAccount: account,
                          onSave: repo.saveAccount,
                          onDelete: () => repo.removeAccount(account.id),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: Space.section),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Text(
                  'Add a credit card when you get one',
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
              ),
            ] else ...[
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
                            style: type.body.copyWith(
                              color: colors.inkSecondary,
                            ),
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
                      InsetGroup(
                        children: [
                          for (final card in cards)
                            _CardRow(
                              card: card,
                              onTap: () => _push(context, Routes.card(card.id)),
                            ),
                        ],
                      ),
                      if (sources != null &&
                          sources.importedCount == 0 &&
                          sources.statementImports == 0)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen,
                            Space.item,
                            Space.screen,
                            0,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isLite
                                      ? 'Import a statement PDF to see due amounts.'
                                      : 'Allow bank SMS or import a statement PDF to see due amounts.',
                                  style: type.caption,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    _push(context, Routes.settings),
                                child: Text(
                                  isLite ? 'Import PDF' : 'Allow SMS',
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: Space.section),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Debit cards & bank accounts',
                        style: type.section,
                      ),
                    ),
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
                  child: Text(
                    'Could not load bank accounts.',
                    style: type.caption,
                  ),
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
                  return InsetGroup(
                    children: [
                      for (final account in accounts)
                        _AccountRow(
                          account: account,
                          fallbackCapabilities: _accountCapabilities(account),
                          onTap: () {
                            final repo = ref.read(clutchRepositoryProvider);
                            showAddAccountSheet(
                              context,
                              initialAccount: account,
                              onSave: repo.saveAccount,
                              onDelete: () => repo.removeAccount(account.id),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: ClutchNavBar(
        currentIndex: 3,
        onSelect: onNavigate == null
            ? null
            : (index) => onNavigate!(ClutchNavBar.routes[index]),
      ),
    );
  }

  String _accountCapabilities(BankAccount account) {
    final parts = <String>[
      if (account.accountLast4 != null) 'A/c · ${account.accountLast4}',
      if (account.hasDebitCard)
        account.debitLast4 != null
            ? 'Debit · ${account.debitLast4}'
            : 'Debit card',
      if (account.upiEnabled) 'UPI',
      'Net banking',
    ];
    return parts.join(' · ');
  }
}

class _CardRow extends ConsumerWidget {
  const _CardRow({required this.card, required this.onTap});

  final UserCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final type = context.type;
    final detail = ref.watch(cardDetailProvider(card.id)).value;
    final dueText = detail != null
        ? 'Due ${shortDate(detail.nextDueDate)}'
        : 'Due day ${card.dueDay}';
    final isUnlisted = detail != null && !detail.rulesKnown;
    final meta = <String>[
      if (isUnlisted)
        'Rewards not in Clutch yet · Share debug report'
      else
        dueText,
      if (card.network == CardNetwork.rupay && card.upiLinked) 'UPI linked',
      if (card.isDefault) 'Default',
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
              _MiniCardBadge(bank: card.bank, network: card.network),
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
              if (detail?.duePaise != null) ...[
                Money(detail!.duePaise!, role: MoneyRole.bodyStrong),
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

class _MiniCardBadge extends StatelessWidget {
  const _MiniCardBadge({required this.bank, required this.network});

  final String bank;
  final CardNetwork network;

  String get _networkShort => switch (network) {
    CardNetwork.visa => 'VISA',
    CardNetwork.mastercard => 'MC',
    CardNetwork.rupay => 'RuPay',
    CardNetwork.amex => 'AMEX',
    CardNetwork.diners => 'DC',
  };

  @override
  Widget build(BuildContext context) {
    final accent = BankAccents.of(bank);
    final colors = context.colors;
    return Container(
      width: 52,
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.xs),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
          width: Space.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 10,
            height: 6,
            decoration: BoxDecoration(
              color: colors.brandOrange.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: Text(
              _networkShort,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: context.type.micro.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.ink,
                height: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends ConsumerWidget {
  const _AccountRow({
    required this.account,
    required this.fallbackCapabilities,
    required this.onTap,
  });

  final BankAccount account;
  final String fallbackCapabilities;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final type = context.type;
    final debitId = account.debitCatalogueId;
    if (debitId == null) {
      return ListTile(
        onTap: onTap,
        leading: Container(
          width: Space.accentBar,
          height: Space.lg,
          decoration: BoxDecoration(
            color: BankAccents.of(account.bank),
            borderRadius: BorderRadius.circular(Radii.full),
          ),
        ),
        title: Text(account.label),
        subtitle: Text(fallbackCapabilities),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (account.isDefault) ...[
              Text('Default', style: type.micro),
              const SizedBox(width: Space.tight),
            ],
            Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
          ],
        ),
      );
    }

    final repo = ref.watch(clutchRepositoryProvider);
    return FutureBuilder<List<CatalogueCardSummary>>(
      future: repo.debitCardsFor(account.bank),
      builder: (context, snapshot) {
        final match = snapshot.data?.where((c) => c.id == debitId).firstOrNull;
        final debitTitle = match != null
            ? '${match.bank} ${match.name}${account.debitLast4 != null ? ' ••${account.debitLast4}' : ''}'
            : account.label;
        return ListTile(
          onTap: onTap,
          leading: Container(
            width: Space.accentBar,
            height: Space.lg,
            decoration: BoxDecoration(
              color: BankAccents.of(account.bank),
              borderRadius: BorderRadius.circular(Radii.full),
            ),
          ),
          title: Text(debitTitle),
          subtitle: Text(
            match != null
                ? '${account.label} · $fallbackCapabilities'
                : fallbackCapabilities,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (account.isDefault) ...[
                Text('Default', style: type.micro),
                const SizedBox(width: Space.tight),
              ],
              Icon(
                ClutchIcons.chevronRight,
                size: Space.screen,
                color: colors.inkSecondary,
              ),
            ],
          ),
        );
      },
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
