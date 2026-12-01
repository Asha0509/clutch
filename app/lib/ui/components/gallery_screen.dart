import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/clutch_theme.dart';
import 'components.dart';

/// Shows all 7 signature components (DESIGN.md §8) in every state.
/// Used during design and golden-tested in light and dark themes.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    this.onToggleTheme,
    this.onOpenPay,
    this.isDark = false,
  });

  final VoidCallback? onToggleTheme;
  final VoidCallback? onOpenPay;
  final bool isDark;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final DateTime _now = DateTime(2026, 12, 2, 19, 40);
  int _amountPaise = rupees(24999);
  int _selectedMethod = 0;

  late final PayOption _bestOption = PayOption(
    methodId: 'c1',
    kind: MethodKind.creditCard,
    label: 'HDFC Millennia',
    bank: 'HDFC',
    last4: '4321',
    valuePaise: rupees(1487),
    savedVsDefaultPaise: rupees(1237),
    reasonLines: const [
      '5% HDFC instant discount at Croma, plus 1% cashback.',
      'Also completes your quarterly milestone.',
    ],
    working: [
      WorkingLine(
        label: 'HDFC instant discount (5%, up to ₹1,500)',
        amountPaise: rupees(1250),
      ),
      WorkingLine(
        label: '1% cashback on the amount charged',
        amountPaise: rupees(237),
      ),
    ],
    offerLabel: '5% instant discount',
    extraDaysToPay: 30,
    completesMilestone: true,
  );

  late final List<PayOption> _otherOptions = [
    PayOption(
      methodId: 'c2',
      kind: MethodKind.creditCard,
      label: 'SBI SimplyCLICK',
      bank: 'SBI',
      last4: '8810',
      valuePaise: rupees(250),
      savedVsDefaultPaise: 0,
      reasonLines: const ['1 point per ₹100.'],
      whyNot: 'No offer at Croma this week',
      working: [
        WorkingLine(
          label: 'Base reward (1 point per ₹100)',
          amountPaise: rupees(250),
        ),
      ],
    ),
    PayOption(
      methodId: 'c3',
      kind: MethodKind.creditCard,
      label: 'Axis ACE',
      bank: 'Axis',
      last4: '2207',
      valuePaise: 0,
      savedVsDefaultPaise: -rupees(250),
      reasonLines: const [],
      whyNot: 'Monthly cap used up',
    ),
  ];

  late final MilestoneStatus _onTrackMilestone = MilestoneStatus(
    cardId: 'c1',
    cardLabel: 'HDFC Millennia',
    rewardLabel: '₹1,000 voucher',
    spentPaise: rupees(112500),
    thresholdPaise: rupees(150000),
    endsOn: _now.add(const Duration(days: 18)),
    onTrack: true,
  );

  late final MilestoneStatus _behindMilestone = MilestoneStatus(
    cardId: 'c2',
    cardLabel: 'SBI SimplyCLICK',
    rewardLabel: '₹499 fee waiver',
    spentPaise: rupees(81600),
    thresholdPaise: rupees(100000),
    endsOn: _now.add(const Duration(days: 41)),
    onTrack: false,
    weeklyNeededPaise: rupees(3140),
  );

  late final List<ClutchAlert> _alerts = [
    ClutchAlert(
      id: 'a3',
      kind: AlertKind.dueDate,
      title: 'Axis ACE bill due in 3 days',
      body: '₹12,480 due on 5 Dec.',
      actionLabel: 'View card',
      deepLink: '/cards/c3',
      createdAt: _now.subtract(const Duration(hours: 9)),
    ),
    ClutchAlert(
      id: 'a1',
      kind: AlertKind.bankChange,
      title: 'HDFC is cutting Millennia rewards',
      body: 'Amazon and Flipkart drop from 5% to 3% on 1 Jan.',
      actionLabel: 'See what it costs you',
      deepLink: '/bank-change/hdfc-millennia-2027-01',
      createdAt: _now,
      impactPaisePerYear: rupees(640),
    ),
    ClutchAlert(
      id: 'a4',
      kind: AlertKind.milestoneClose,
      title: 'HDFC Millennia milestone in reach',
      body: '₹37,500 left for a ₹1,000 voucher by 20 Dec.',
      actionLabel: 'Check progress',
      deepLink: '/cards/c1',
      createdAt: _now.subtract(const Duration(hours: 12)),
    ),
  ];

  void _openWorking(PayOption option, {bool stale = false}) {
    showWorkingSheet(
      context,
      option: option,
      checkedAt: stale
          ? _now.subtract(const Duration(days: 3))
          : _now.subtract(const Duration(hours: 2)),
      now: _now,
      catalogueVersion: '2026.12.02-1',
      merchantName: 'Croma',
      sources: [Uri.parse('https://hdfcbank.com/personal/pay/cards/millennia')],
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Components'),
        actions: [
          if (widget.onOpenPay != null)
            TextButton(
              onPressed: widget.onOpenPay,
              child: const Text('Pay screen'),
            ),
          if (widget.onToggleTheme != null)
            TextButton(
              onPressed: widget.onToggleTheme,
              child: Text(widget.isDark ? 'Light' : 'Dark'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: Space.xl),
        children: [
          const _SectionHeader('1. SuggestionPanel'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: SuggestionPanel(
              option: _bestOption,
              checkedAt: _now.subtract(const Duration(hours: 2)),
              now: _now,
              onOpenWorking: () => _openWorking(_bestOption),
            ),
          ),
          const SizedBox(height: Space.item),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: SuggestionPanel(
              option: null,
              checkedAt: null,
              now: _now,
              isLoading: true,
              onOpenWorking: null,
            ),
          ),
          const SizedBox(height: Space.section),
          const _SectionHeader('2. MethodRow'),
          const Divider(),
          for (var i = 0; i < _otherOptions.length; i++) ...[
            MethodRow(
              option: _otherOptions[i],
              selected: _selectedMethod == i,
              onTap: () {
                setState(() => _selectedMethod = i);
                _openWorking(_otherOptions[i]);
              },
            ),
            const Divider(),
          ],
          const SizedBox(height: Space.section),
          const _SectionHeader('3. WorkingSheet'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Wrap(
              spacing: Space.item,
              runSpacing: Space.tight,
              children: [
                OutlinedButton(
                  onPressed: () => _openWorking(_bestOption),
                  child: const Text('Open fresh receipt'),
                ),
                OutlinedButton(
                  onPressed: () => _openWorking(_bestOption, stale: true),
                  child: const Text('Open stale receipt'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.section),
          const _SectionHeader('4. ProgressLine'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Column(
              children: [
                ProgressLine.fromMilestone(_onTrackMilestone, now: _now),
                const Divider(),
                ProgressLine.fromMilestone(_behindMilestone, now: _now),
              ],
            ),
          ),
          const SizedBox(height: Space.section),
          const _SectionHeader('5. AmountField'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AmountField(
                  initialPaise: _amountPaise,
                  onChangedPaise: (v) => setState(() => _amountPaise = v),
                ),
                const SizedBox(height: Space.item),
                AmountField(
                  label: 'With error',
                  initialPaise: 0,
                  errorText: 'Enter an amount above ₹0',
                  onChangedPaise: (_) {},
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.section),
          const _SectionHeader('6. AlertRow'),
          const Divider(),
          for (final alert in _alerts) ...[
            AlertRow.fromAlert(alert, onAction: () {}),
            const Divider(),
          ],
          const SizedBox(height: Space.section),
          const _SectionHeader('7. Money'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Column(
              children: [
                _MoneySample(
                  label: 'Hero positive',
                  child: Money(
                    rupees(1487),
                    role: MoneyRole.hero,
                    tone: MoneyTone.positive,
                  ),
                ),
                const Divider(),
                _MoneySample(
                  label: 'Neutral Indian grouping',
                  child: Money(
                    rupees(124999),
                    role: MoneyRole.bodyStrong,
                    tone: MoneyTone.neutral,
                  ),
                ),
                const Divider(),
                _MoneySample(
                  label: 'Signed positive',
                  child: Money(
                    rupees(125),
                    role: MoneyRole.body,
                    tone: MoneyTone.bySign,
                    signed: true,
                  ),
                ),
                const Divider(),
                _MoneySample(
                  label: 'Negative fee',
                  child: Money(
                    -rupees(640),
                    role: MoneyRole.body,
                    tone: MoneyTone.bySign,
                  ),
                ),
                const Divider(),
                _MoneySample(
                  label: 'With paise',
                  child: Money(
                    12499950,
                    role: MoneyRole.caption,
                    tone: MoneyTone.muted,
                    showPaise: true,
                  ),
                ),
                const SizedBox(height: Space.tight),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'Current AmountField value: ${formatRupees(_amountPaise)}',
                    style: type.caption,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.xs,
        Space.screen,
        Space.item,
      ),
      child: Text(title, style: context.type.section),
    );
  }
}

class _MoneySample extends StatelessWidget {
  const _MoneySample({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.item),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.type.body)),
          const SizedBox(width: Space.md),
          child,
        ],
      ),
    );
  }
}
