import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import '../wallet/add_account_sheet.dart';
import '../wallet/add_card_screen.dart';

/// SPEC §5 Onboarding:
/// Value in 3 points -> privacy promise -> PIN/biometric -> add cards &
/// accounts -> connect bank SMS (with Android 13+/15+ restricted-settings
/// walkthrough and manual-mode fallback) -> default card -> Home.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.onFinish});

  final VoidCallback? onFinish;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _lockEnabled = false;
  bool _lockBusy = false;
  bool _showRestrictedHelp = false;
  bool _manualMode = false;

  @override
  void initState() {
    super.initState();
    _loadLock();
  }

  Future<void> _loadLock() async {
    final enabled = await ref.read(clutchRepositoryProvider).appLockEnabled();
    if (!mounted) return;
    setState(() => _lockEnabled = enabled);
  }

  Future<void> _toggleLock(bool value) async {
    if (_lockBusy) return;
    setState(() => _lockBusy = true);
    try {
      final result = await ref.read(clutchRepositoryProvider).setAppLock(value);
      if (!mounted) return;
      setState(() => _lockEnabled = result);
    } finally {
      if (mounted) setState(() => _lockBusy = false);
    }
  }

  Future<void> _setDefaultCard(List<UserCard> cards, String selectedId) async {
    final repo = ref.read(clutchRepositoryProvider);
    for (final c in cards) {
      if (c.isDefault != (c.id == selectedId)) {
        await repo.saveCard(
          UserCard(
            id: c.id,
            catalogueCardId: c.catalogueCardId,
            bank: c.bank,
            name: c.name,
            last4: c.last4,
            network: c.network,
            billingDay: c.billingDay,
            dueDay: c.dueDay,
            anniversaryMonth: c.anniversaryMonth,
            isDefault: c.id == selectedId,
            paysInFull: c.paysInFull,
            pointsBalance: c.pointsBalance,
            upiLinked: c.upiLinked,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
          const SizedBox(height: Space.item),
          const _ValueRow(
            icon: ClutchIcons.qrCodeScanner,
            title: 'Best card before checkout',
            body: 'Scan any QR or pick an online store to see exact ₹ saved.',
          ),
          const SizedBox(height: Space.tight),
          const _ValueRow(
            icon: ClutchIcons.barChart,
            title: 'Automatic spend & milestone tracking',
            body: 'Reads bank SMS on your phone. Raw text is never stored.',
          ),
          const SizedBox(height: Space.tight),
          const _ValueRow(
            icon: ClutchIcons.notifications,
            title: 'Catch slow leaks early',
            body: 'Alerts for renewal fees, caps, expiring points & rule changes.',
          ),
          const SizedBox(height: Space.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(Radii.surface),
              border: Border.all(color: colors.hairline, width: Space.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Text(
                'Privacy promise: everything stays encrypted on this phone. '
                'No bank logins, no full card numbers, no CVV or PIN, ever.',
                style: type.caption.copyWith(color: colors.ink),
              ),
            ),
          ),
          const SizedBox(height: Space.lg),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('1. Lock Clutch with PIN or biometric'),
            subtitle: const Text('Recommended · uses your phone screen lock'),
            value: _lockEnabled,
            onChanged: _lockBusy ? null : _toggleLock,
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('2. Add your credit cards'),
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
            title: const Text('3. Add a bank account'),
            subtitle: Text(
              accounts.isEmpty
                  ? 'Optional · for UPI, debit card & net-banking comparisons'
                  : '${accounts.length} added',
            ),
            trailing: const Icon(ClutchIcons.chevronRight),
            onTap: () => showAddAccountSheet(
              context,
              onSave: ref.read(clutchRepositoryProvider).saveAccount,
            ),
          ),
          const Divider(),
          const SizedBox(height: Space.item),
          Text('4. Connect bank SMS (optional)', style: type.section),
          const SizedBox(height: Space.xs),
          Text(
            'Import the last 180 days of bank SMS on your device to auto-track '
            'spends, billing cycles, milestones and autopays.',
            style: type.caption,
          ),
          const SizedBox(height: Space.tight),
          // TODO(issue #6): Wire startSmsImport() and show progress +
          // "Found X transactions on Y cards" once added to ClutchRepository.
          Wrap(
            spacing: Space.tight,
            runSpacing: Space.tight,
            children: [
              OutlinedButton(
                onPressed: () => setState(() {
                  _showRestrictedHelp = !_showRestrictedHelp;
                  _manualMode = false;
                }),
                child: Text(
                  _showRestrictedHelp
                      ? 'Hide Android setup steps'
                      : 'How to allow SMS on Android 13+',
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _manualMode = true),
                child: const Text('Use manual mode instead'),
              ),
            ],
          ),
          if (_showRestrictedHelp) ...[
            const SizedBox(height: Space.tight),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(
                  color: colors.hairline,
                  width: Space.hairline,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Android 13–15 sideloaded APK permission step',
                      style: type.bodyStrong,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      '1. Open Settings → Apps → Clutch (App info)\n'
                      '2. Tap ⋮ (top right) → Allow restricted settings\n'
                      '3. Confirm with your phone PIN or fingerprint\n'
                      '4. Return to Clutch → Settings → Data sources to enable bank SMS.',
                      style: type.caption.copyWith(color: colors.ink),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_manualMode) ...[
            const SizedBox(height: Space.xs),
            Text(
              'Manual mode active — you can log payments and import statement PDFs anytime.',
              style: type.caption.copyWith(color: colors.positive),
            ),
          ],
          if (cards.isNotEmpty) ...[
            const SizedBox(height: Space.lg),
            const Divider(),
            const SizedBox(height: Space.item),
            Text('5. Choose your default card', style: type.section),
            const SizedBox(height: Space.tight),
            Wrap(
              spacing: Space.tight,
              runSpacing: Space.tight,
              children: [
                for (final card in cards)
                  ChoiceChip(
                    label: Text(card.label),
                    selected: card.isDefault,
                    onSelected: (_) => _setDefaultCard(cards, card.id),
                  ),
              ],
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
          child: FilledButton(
            onPressed: () {
              if (widget.onFinish != null) {
                widget.onFinish!();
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

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Space.xxs),
          child: Icon(icon, size: Space.screen, color: colors.ink),
        ),
        const SizedBox(width: Space.item),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type.bodyStrong),
              Text(body, style: type.caption),
            ],
          ),
        ),
      ],
    );
  }
}
