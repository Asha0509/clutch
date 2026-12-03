import 'dart:async';

import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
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

/// Flagship progressive Onboarding (SPEC §5):
/// - Phase 1: Clean 3-frame swipe welcome carousel (no clunky AppBar).
/// - Phase 2: Focused 3-step guided setup (Wallet -> Live sample + SMS -> Lock
///   & default card) with slim animated progress bar.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.onFinish});

  final VoidCallback? onFinish;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _introController = PageController();
  final TextEditingController _pinController = TextEditingController();

  // 0..2 = 3-frame intro carousel, 3..5 = 3-step setup flow.
  int _phase = 0;
  int _introPage = 0;

  bool _lockEnabled = false;
  bool _hasPin = false;
  bool _lockBusy = false;
  SmsAccess _smsAccess = SmsAccess.notAsked;
  bool _manualMode = false;
  bool _skippedDetected = false;
  ImportProgress? _progress;
  StreamSubscription<ImportProgress>? _importSub;

  bool get _inIntro => _phase == 0;
  int get _setupStep => _phase - 1; // 0 = Wallet, 1 = SMS, 2 = Security

  @override
  void initState() {
    super.initState();
    _loadSecurity();
  }

  @override
  void dispose() {
    _importSub?.cancel();
    _introController.dispose();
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

  void _finish() {
    if (widget.onFinish != null) {
      widget.onFinish!();
    } else {
      context.go(Routes.home);
    }
  }

  void _advanceIntro() {
    HapticFeedback.selectionClick();
    if (_introPage < 2) {
      _introController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      setState(() => _phase = 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final accounts = ref.watch(accountsProvider).value ?? const <BankAccount>[];
    final detected =
        ref.watch(detectedMethodsProvider).value ?? const <DetectedMethod>[];
    final colors = context.colors;
    final type = context.type;

    if (_inIntro) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.item,
                  Space.tight,
                  Space.tight,
                ),
                child: Row(
                  children: [
                    const ClutchBrandWordmark(height: 28),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(() => _phase = 1),
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _introController,
                  onPageChanged: (i) => setState(() => _introPage = i),
                  children: const [
                    _IntroFrame(
                      preview: _PayPreviewVisual(),
                      title: 'Your cards owe you money. We collect.',
                      subtitle: 'Before you pay, Clutch tells you which card or UPI option saves the most — with the exact ₹ working.',
                    ),
                    _IntroFrame(
                      preview: _LeakPreviewVisual(),
                      title: 'Catch slow leaks early.',
                      subtitle: 'Automatic tracking for monthly caps, milestones, renewal fees, expiring points and silent bank devaluations.',
                    ),
                    _IntroFrame(
                      preview: _PrivacyPreviewVisual(),
                      title: 'Everything stays on your phone.',
                      subtitle: 'Encrypted on-device storage with zero bank logins, zero full card numbers, and raw SMS discarded immediately.',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.tight,
                  Space.screen,
                  Space.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 3; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(
                              horizontal: Space.xs,
                            ),
                            height: 6,
                            width: _introPage == i ? 24 : 6,
                            decoration: BoxDecoration(
                              color: _introPage == i
                                  ? colors.primary
                                  : colors.hairline,
                              borderRadius: BorderRadius.circular(Radii.full),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.lg),
                    FilledButton(
                      onPressed: _advanceIntro,
                      child: Text(_introPage == 2 ? 'Get started' : 'Next'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Phase 2: Clean 3-step guided setup.
    final stepTitles = const [
      'Add your wallet',
      'Connect bank SMS',
      'Protect your data',
    ];
    final progress = (_setupStep + 1) / 3;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.tight,
                Space.tight,
                Space.md,
                Space.tight,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _phase -= 1),
                    tooltip: 'Back',
                    icon: const Icon(ClutchIcons.arrowBack),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Step ${_setupStep + 1} of 3 · ${stepTitles[_setupStep]}',
                          style: type.caption,
                        ),
                        const SizedBox(height: Space.xs),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Radii.full),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            backgroundColor: colors.hairline,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                  TextButton(onPressed: _finish, child: const Text('Skip')),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(_setupStep),
                  child: switch (_setupStep) {
                    0 => _buildWalletStep(cards, accounts, colors, type),
                    1 => _buildSmsStep(cards, detected, colors, type),
                    _ => _buildSecurityStep(cards, colors, type),
                  },
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: colors.background,
                border: Border(
                  top: BorderSide(
                    color: colors.hairline,
                    width: Space.hairline,
                  ),
                ),
              ),
              padding: const EdgeInsets.all(Space.md),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    if (_setupStep < 2) {
                      setState(() => _phase += 1);
                    } else {
                      _finish();
                    }
                  },
                  child: Text(_setupStep < 2 ? 'Continue' : 'Continue to Home'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletStep(
    List<UserCard> cards,
    List<BankAccount> accounts,
    ClutchColors colors,
    ClutchType type,
  ) {
    return ListView(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        Text('Which cards do you use?', style: type.title),
        const SizedBox(height: Space.xs),
        Text(
          'Add just the card names and last 4 digits — never card numbers, CVV, or PIN.',
          style: type.body.copyWith(color: colors.inkSecondary),
        ),
        const SizedBox(height: Space.lg),
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.surface),
            side: BorderSide(color: colors.hairline, width: Space.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                title: const Text('Add credit cards'),
                subtitle: Text(
                  cards.isEmpty
                      ? 'Pick from 30+ verified Indian cards'
                      : '${cards.length} added',
                ),
                trailing: const Icon(ClutchIcons.chevronRight),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AddCardScreen(),
                  ),
                ),
              ),
              const Divider(indent: Space.md, endIndent: Space.md),
              ListTile(
                title: const Text('Add a bank account'),
                subtitle: Text(
                  accounts.isEmpty
                      ? 'Optional · for UPI, debit card & net-banking'
                      : '${accounts.length} added',
                ),
                trailing: const Icon(ClutchIcons.chevronRight),
                onTap: () => showAddAccountSheet(
                  context,
                  onSave: ref.read(clutchRepositoryProvider).saveAccount,
                ),
              ),
            ],
          ),
        ),
        if (cards.isNotEmpty) ...[
          const SizedBox(height: Space.lg),
          Text('Your cards', style: type.section),
          const SizedBox(height: Space.tight),
          Wrap(
            spacing: Space.tight,
            runSpacing: Space.tight,
            children: [
              for (final c in cards)
                Chip(
                  avatar: CircleAvatar(
                    backgroundColor: BankAccents.of(c.bank),
                    radius: 6,
                  ),
                  label: Text('${c.label} · ${c.last4}'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSmsStep(
    List<UserCard> cards,
    List<DetectedMethod> detected,
    ClutchColors colors,
    ClutchType type,
  ) {
    return ListView(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        if (cards.isNotEmpty) ...[
          _SampleSuggestionCard(cardsKey: cards.map((c) => c.id).join(',')),
          const SizedBox(height: Space.lg),
        ],
        Text('Auto-track spends from bank SMS', style: type.title),
        const SizedBox(height: Space.xs),
        Text(
          'Clutch reads only financial sender IDs on your device (last 180 days) to track caps, billing cycles, milestones and autopays. Raw SMS text is never stored.',
          style: type.body.copyWith(color: colors.inkSecondary),
        ),
        const SizedBox(height: Space.lg),
        Wrap(
          spacing: Space.tight,
          runSpacing: Space.tight,
          children: [
            FilledButton.tonal(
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
          const SizedBox(height: Space.md),
          DecoratedBox(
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
          const SizedBox(height: Space.md),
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
          if (_progress!.done && detected.isNotEmpty && !_skippedDetected) ...[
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
          const SizedBox(height: Space.tight),
          Text(
            'Manual mode active — you can log payments and import statement PDFs anytime.',
            style: type.caption.copyWith(color: colors.positive),
          ),
        ],
      ],
    );
  }

  Widget _buildSecurityStep(
    List<UserCard> cards,
    ClutchColors colors,
    ClutchType type,
  ) {
    return ListView(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        Text('Keep Clutch private', style: type.title),
        const SizedBox(height: Space.xs),
        Text(
          'Lock Clutch with your fingerprint, face, or a quick PIN, and pick the default card we compare savings against.',
          style: type.body.copyWith(color: colors.inkSecondary),
        ),
        const SizedBox(height: Space.lg),
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.surface),
            side: BorderSide(color: colors.hairline, width: Space.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Biometric or screen lock'),
                  subtitle: const Text('Recommended · uses phone security'),
                  value: _lockEnabled,
                  onChanged: _lockBusy ? null : _toggleLock,
                ),
                const Divider(),
                const SizedBox(height: Space.tight),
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
              ],
            ),
          ),
        ),
        if (cards.isNotEmpty) ...[
          const SizedBox(height: Space.lg),
          Text('Default card', style: type.section),
          const SizedBox(height: Space.xs),
          Text(
            'We measure extra rupees saved against this baseline card.',
            style: type.caption,
          ),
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
    );
  }
}

class _IntroFrame extends StatelessWidget {
  const _IntroFrame({
    required this.preview,
    required this.title,
    required this.subtitle,
  });

  final Widget preview;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          preview,
          const SizedBox(height: Space.xl),
          Text(title, style: type.title),
          const SizedBox(height: Space.tight),
          Text(subtitle, style: type.body.copyWith(color: colors.inkSecondary)),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

class _PayPreviewVisual extends StatelessWidget {
  const _PayPreviewVisual();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ClutchColors.light.primary,
        borderRadius: BorderRadius.circular(Radii.surface),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Swiggy · ₹1,200',
              style: type.caption.copyWith(
                color: ClutchColors.light.onPrimary.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Use HDFC Swiggy',
              style: type.title.copyWith(color: ClutchColors.light.onPrimary),
            ),
            const SizedBox(height: Space.tight),
            Row(
              children: [
                Text(
                  '+₹120 saved',
                  style: type.section.copyWith(
                    color: ClutchColors.dark.positive,
                  ),
                ),
                const SizedBox(width: Space.tight),
                Text(
                  '· 10% cashback vs 1% default',
                  style: type.caption.copyWith(
                    color: ClutchColors.light.onPrimary.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LeakPreviewVisual extends StatelessWidget {
  const _LeakPreviewVisual();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.surface),
        border: Border.all(color: colors.hairline, width: Space.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: Space.xs,
                  height: Space.xs,
                  decoration: BoxDecoration(
                    color: colors.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: Space.tight),
                Text('Policy change caught', style: type.micro),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text('HDFC Millennia reward cut', style: type.bodyStrong),
            Text(
              '−₹640/yr impact priced on your actual spend',
              style: type.caption.copyWith(color: colors.negative),
            ),
            const SizedBox(height: Space.md),
            const Divider(),
            const SizedBox(height: Space.item),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Milestone voucher', style: type.bodyStrong),
                Text(
                  '75% · On track',
                  style: type.caption.copyWith(color: colors.positive),
                ),
              ],
            ),
            const SizedBox(height: Space.tight),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.full),
              child: LinearProgressIndicator(
                value: 0.75,
                minHeight: 4,
                backgroundColor: colors.hairline,
                valueColor: AlwaysStoppedAnimation<Color>(colors.positive),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyPreviewVisual extends StatelessWidget {
  const _PrivacyPreviewVisual();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    const points = [
      'Zero bank logins or net-banking passwords',
      'Zero full card numbers, CVV, or PINs',
      'Encrypted on-device database; raw SMS never saved',
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.surface),
        border: Border.all(color: colors.hairline, width: Space.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < points.length; i++) ...[
              if (i > 0) const SizedBox(height: Space.item),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    ClutchIcons.checkCircle,
                    size: Space.screen,
                    color: colors.positive,
                  ),
                  const SizedBox(width: Space.item),
                  Expanded(child: Text(points[i], style: type.bodyStrong)),
                ],
              ),
            ],
          ],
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
