import 'dart:async';

import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/brand_logo.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import '../wallet/add_account_sheet.dart';
import '../wallet/add_card_screen.dart';
import '../wallet/detected_methods_sheet.dart';

/// SPEC §5 Onboarding:
/// Value in 3 points -> privacy promise -> PIN & biometric -> add cards &
/// accounts -> Connect data via [ClutchRepository.requestSmsAccess] (with
/// restricted-settings walkthrough + [ClutchRepository.openRestrictedSettings])
/// and live [ClutchRepository.importSmsHistory] -> default card -> Home.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.onFinish});

  final VoidCallback? onFinish;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _pinController = TextEditingController();
  bool _lockEnabled = false;
  bool _hasPin = false;
  bool _lockBusy = false;
  SmsAccess _smsAccess = SmsAccess.notAsked;
  bool _manualMode = false;
  bool _skippedDetected = false;
  ImportProgress? _progress;
  StreamSubscription<ImportProgress>? _importSub;

  @override
  void initState() {
    super.initState();
    _loadSecurity();
  }

  @override
  void dispose() {
    _importSub?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadSecurity() async {
    final repo = ref.read(clutchRepositoryProvider);
    final enabled = await repo.appLockEnabled();
    final hasPin = await repo.hasPin();
    if (!mounted) return;
    setState(() {
      _lockEnabled = enabled;
      _hasPin = hasPin;
    });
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

  Future<void> _savePin() async {
    final pin = _pinController.text.trim();
    if (pin.length < 4) return;
    await ref.read(clutchRepositoryProvider).setPin(pin);
    if (!mounted) return;
    _pinController.clear();
    setState(() => _hasPin = true);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Clutch PIN saved.')));
  }

  Future<void> _requestSms() async {
    final repo = ref.read(clutchRepositoryProvider);
    final access = await repo.requestSmsAccess();
    if (!mounted) return;
    setState(() {
      _smsAccess = access;
      _manualMode = false;
    });
    if (access == SmsAccess.granted) {
      _startImport();
    }
  }

  void _startImport() {
    _importSub?.cancel();
    _importSub = ref.read(clutchRepositoryProvider).importSmsHistory().listen((
      p,
    ) {
      if (!mounted) return;
      setState(() => _progress = p);
    });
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
            conditionsOff: c.conditionsOff,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final detected =
        ref.watch(detectedMethodsProvider).value ?? const <DetectedMethod>[];
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Welcome to Clutch')),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          const ClutchBrandWordmark(height: 32),
          const SizedBox(height: Space.item),
          Text('Your cards owe you money. We collect.', style: type.title),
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
            title: const Text('1. Lock Clutch with biometric or screen lock'),
            subtitle: const Text('Recommended · uses your phone screen lock'),
            value: _lockEnabled,
            onChanged: _lockBusy ? null : _toggleLock,
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: _hasPin
                        ? 'Change app PIN (PIN active)'
                        : 'Set 4–6 digit app PIN (optional)',
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: Space.tight),
              OutlinedButton(
                onPressed: _savePin,
                child: const Text('Save PIN'),
              ),
            ],
          ),
          const SizedBox(height: Space.item),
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
          if (cards.isNotEmpty) ...[
            const SizedBox(height: Space.item),
            _SampleSuggestionCard(cardsKey: cards.map((c) => c.id).join(',')),
          ],
          const SizedBox(height: Space.item),
          Text('4. Connect bank SMS (optional)', style: type.section),
          const SizedBox(height: Space.xs),
          Text(
            'Import the last 180 days of bank SMS on your device to auto-track '
            'spends, billing cycles, milestones and autopays.',
            style: type.caption,
          ),
          const SizedBox(height: Space.tight),
          Wrap(
            spacing: Space.tight,
            runSpacing: Space.tight,
            children: [
              OutlinedButton(
                onPressed: _requestSms,
                child: const Text('Allow bank SMS'),
              ),
              TextButton(
                onPressed: () => setState(() => _manualMode = true),
                child: const Text('Skip (manual mode)'),
              ),
            ],
          ),
          if (_smsAccess == SmsAccess.restricted) ...[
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
                      'Allow restricted settings (Android 13–15)',
                      style: type.bodyStrong,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      '1. Tap "Open App info" below\n'
                      '2. Tap ⋮ (top right) → Allow restricted settings\n'
                      '3. Confirm with your phone PIN or fingerprint\n'
                      '4. Return here and tap "Allow bank SMS" again.',
                      style: type.caption.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: Space.tight),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(clutchRepositoryProvider)
                          .openRestrictedSettings(),
                      child: const Text('Open App info'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_progress != null) ...[
            const SizedBox(height: Space.item),
            LinearProgressIndicator(
              value: _progress!.total == 0
                  ? null
                  : (_progress!.scanned / _progress!.total).clamp(0, 1),
            ),
            const SizedBox(height: Space.xs),
            Text(
              _progress!.done
                  ? 'Found ${_progress!.transactions} transactions on ${_progress!.cards} cards.'
                  : 'Scanning ${_progress!.scanned}/${_progress!.total} SMS · found ${_progress!.transactions} transactions…',
              style: type.caption.copyWith(color: colors.positive),
            ),
            if (_progress!.done &&
                detected.isNotEmpty &&
                !_skippedDetected) ...[
              const SizedBox(height: Space.md),
              const Divider(),
              const SizedBox(height: Space.item),
              Text('We found these in your SMS', style: type.section),
              const SizedBox(height: Space.xs),
              DetectedMethodsList(
                methods: detected,
                onSkip: () => setState(() => _skippedDetected = true),
              ),
            ],
          ],
          if (_smsAccess == SmsAccess.denied || _manualMode) ...[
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

class _SampleSuggestionCard extends ConsumerStatefulWidget {
  const _SampleSuggestionCard({required this.cardsKey});

  final String cardsKey;

  @override
  ConsumerState<_SampleSuggestionCard> createState() =>
      _SampleSuggestionCardState();
}

class _SampleSuggestionCardState extends ConsumerState<_SampleSuggestionCard> {
  Recommendation? _recommendation;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void didUpdateWidget(covariant _SampleSuggestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardsKey != widget.cardsKey) {
      _load();
    }
  }

  Future<void> _load() async {
    final repo = ref.read(clutchRepositoryProvider);
    final now = ref.read(clockProvider)();
    final sample = Purchase(
      amountPaise: rupees(1200),
      merchant: const Merchant(name: 'Swiggy', category: SpendCategory.dining),
      channel: PayChannel.online,
      at: now,
    );
    try {
      final rec = await repo.recommend(sample);
      if (!mounted) return;
      setState(() => _recommendation = rec);
    } catch (_) {
      // Ignore sample errors during onboarding.
    }
  }

  @override
  Widget build(BuildContext context) {
    final rec = _recommendation;
    if (rec == null) return const SizedBox.shrink();
    final colors = context.colors;
    final type = context.type;
    final best = rec.best;
    final gainText = best.savedVsDefaultPaise > 0
        ? 'saves ${formatRupees(best.savedVsDefaultPaise)}'
        : 'earns ${formatRupees(best.valuePaise)}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.surface),
        border: Border.all(color: colors.hairline, width: Space.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Example with your cards', style: type.micro),
            const SizedBox(height: Space.xxs),
            Text(
              '₹1,200 at Swiggy → ${best.label} $gainText',
              style: type.bodyStrong.copyWith(color: colors.positive),
            ),
            if (best.reasonLines.isNotEmpty) ...[
              const SizedBox(height: Space.xxs),
              Text(best.reasonLines.first, style: type.caption),
            ],
          ],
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
