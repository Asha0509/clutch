import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

const _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _monthName(int month) => _fullMonths[(month - 1).clamp(0, 11)];

/// Renewal decision screen: shows a personalised [RenewalAdvice] verdict and
/// rupee working when available, or plain general options when the card's fee
/// is not known.
class RenewalDecisionScreen extends ConsumerStatefulWidget {
  const RenewalDecisionScreen({super.key, required this.cardId});

  final String cardId;

  @override
  ConsumerState<RenewalDecisionScreen> createState() =>
      _RenewalDecisionScreenState();
}

class _RenewalDecisionScreenState extends ConsumerState<RenewalDecisionScreen> {
  List<MilestoneStatus> _milestones = const [];
  RenewalAdvice? _advice;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final repo = ref.read(clutchRepositoryProvider);
    List<MilestoneStatus> items = const [];
    RenewalAdvice? advice;
    try {
      items = await repo.milestones(widget.cardId);
    } catch (_) {
      items = const [];
    }
    try {
      advice = await repo.renewalAdvice(widget.cardId);
    } catch (_) {
      advice = null;
    }
    if (!mounted) return;
    setState(() {
      _milestones = items;
      _advice = advice;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final card = cards.where((c) => c.id == widget.cardId).firstOrNull;
    final detail = ref.watch(cardDetailProvider(widget.cardId)).value;
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final advice = _advice;
    final annualFeePaise = detail?.annualFeePaise;
    final feeDueOn = detail?.feeDueOn;
    final hasFee = annualFeePaise != null && annualFeePaise > 0;
    final renewalSentence = [
      if (hasFee) 'Annual fee ${formatRupees(annualFeePaise)}',
      if (feeDueOn != null)
        '${hasFee ? 'due' : 'Due'} ${shortDate(feeDueOn)}'
      else if (card != null && (detail?.asksRenewalMonth ?? true) && hasFee)
        'renews in ${_monthName(card.anniversaryMonth)}',
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('Renewal decision')),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          if (advice != null) ...[
            _AdviceHero(advice: advice, card: card),
            if (advice.verdict != RenewalVerdict.tooEarly) ...[
              const SizedBox(height: Space.section),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  0,
                  Space.screen,
                  Space.tight,
                ),
                child: Text('The working', style: type.section),
              ),
              _WorkingSection(advice: advice),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.tight,
                  Space.screen,
                  0,
                ),
                child: Text(
                  'An estimate from your payments. Benefits count only if you marked them as used.',
                  style: type.caption,
                ),
              ),
            ],
          ] else if (card != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(Radii.surface),
                  border: Border.all(
                    color: colors.hairline,
                    width: Space.hairline,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                            child: Text(
                              '${card.label} · ${card.last4}',
                              style: type.title,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.tight),
                      Text(
                        '${renewalSentence.isNotEmpty ? '$renewalSentence. ' : ''}Review your waiver progress before the fee posts.',
                        style: type.body.copyWith(color: colors.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (!_loading && _milestones.isNotEmpty) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text('Waiver & milestone progress', style: type.section),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Column(
                children: [
                  for (final m in _milestones)
                    ProgressLine.fromMilestone(m, now: now),
                ],
              ),
            ),
          ],
          if (!_loading && advice == null) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text('Options before renewal', style: type.section),
            ),
            const SizedBox(height: Space.tight),
            const Divider(),
            const ListTile(
              title: Text('Hit the spend waiver naturally'),
              subtitle: Text(
                'Route regular bills or groceries here only if you would spend anyway.',
              ),
            ),
            const Divider(),
            const ListTile(
              title: Text('Ask the bank for a fee reversal or downgrade'),
              subtitle: Text(
                'Call card support before your renewal month to check retention or lifetime-free options.',
              ),
            ),
            const Divider(),
            const ListTile(
              title: Text('Close before the fee posts'),
              subtitle: Text(
                'Redeem any remaining points first so nothing expires on closure.',
              ),
            ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}

class _AdviceHero extends StatelessWidget {
  const _AdviceHero({required this.advice, this.card});

  final RenewalAdvice advice;
  final UserCard? card;

  String get _headline => switch (advice.verdict) {
    RenewalVerdict.free => 'No fee to pay this year',
    RenewalVerdict.keep => 'Worth keeping',
    RenewalVerdict.reachWaiver =>
      advice.leftToWaivePaise != null
          ? 'Spend ${formatRupees(advice.leftToWaivePaise!)} more to waive the fee'
          : 'Spend more to waive the fee',
    RenewalVerdict.askOrClose => 'Ask the bank to waive the fee, or close it',
    RenewalVerdict.tooEarly => 'Clutch needs about two months of payments',
  };

  String? get _subline => switch (advice.verdict) {
    RenewalVerdict.free => null,
    RenewalVerdict.keep => null,
    RenewalVerdict.reachWaiver => 'Only if you would spend it anyway',
    RenewalVerdict.askOrClose => 'Redeem your points first',
    RenewalVerdict.tooEarly =>
      '${advice.daysKnown} of ${advice.daysNeeded} days',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final accent = switch (advice.verdict) {
      RenewalVerdict.free || RenewalVerdict.keep => colors.positive,
      RenewalVerdict.reachWaiver => colors.warning,
      RenewalVerdict.askOrClose => colors.negative,
      RenewalVerdict.tooEarly => colors.inkSecondary,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: DecoratedBox(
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
              if (card != null) ...[
                Row(
                  children: [
                    Container(
                      width: Space.accentBar,
                      height: Space.md,
                      decoration: BoxDecoration(
                        color: BankAccents.of(card!.bank),
                        borderRadius: BorderRadius.circular(Radii.full),
                      ),
                    ),
                    const SizedBox(width: Space.tight),
                    Expanded(
                      child: Text(
                        advice.verdict == RenewalVerdict.free
                            ? '${card!.label} · ${card!.last4}'
                            : '${card!.label} · ${card!.last4} · Renews ${shortDate(advice.renewsOn)}',
                        style: type.caption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.tight),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: Container(
                      width: Space.xs,
                      height: Space.xs,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                  Expanded(child: Text(_headline, style: type.title)),
                ],
              ),
              if (_subline != null) ...[
                const SizedBox(height: Space.xs),
                Padding(
                  padding: const EdgeInsets.only(left: Space.md),
                  child: Text(
                    _subline!,
                    style: type.body.copyWith(color: colors.inkSecondary),
                  ),
                ),
              ],
              if (advice.verdict == RenewalVerdict.tooEarly &&
                  advice.daysNeeded > 0) ...[
                const SizedBox(height: Space.item),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.full),
                  child: LinearProgressIndicator(
                    value: (advice.daysKnown / advice.daysNeeded).clamp(
                      0.0,
                      1.0,
                    ),
                    minHeight: 6,
                    backgroundColor: colors.hairline,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkingSection extends StatelessWidget {
  const _WorkingSection({required this.advice});

  final RenewalAdvice advice;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      if (advice.extraRewardsPaise != 0)
        _WorkingLine(
          label: 'More rewards than your other cards',
          amountPaise: advice.extraRewardsPaise,
          tone: advice.extraRewardsPaise > 0
              ? MoneyTone.positive
              : MoneyTone.negative,
        ),
      if (advice.milestonesPaise != 0)
        _WorkingLine(
          label: 'Milestones reached',
          amountPaise: advice.milestonesPaise,
          tone: MoneyTone.positive,
        ),
      if (advice.benefitsUsedPaise != 0)
        _WorkingLine(
          label: 'Benefits you used',
          amountPaise: advice.benefitsUsedPaise,
          tone: MoneyTone.positive,
        ),
      if (advice.feePaise != 0)
        _WorkingLine(
          label: 'Fee with GST',
          amountPaise: -advice.feePaise,
          tone: MoneyTone.negative,
        ),
      _WorkingLine(
        label: 'Result',
        amountPaise: advice.netPaise,
        tone: advice.netPaise > 0
            ? MoneyTone.positive
            : (advice.netPaise < 0 ? MoneyTone.negative : MoneyTone.neutral),
        emphasized: true,
      ),
    ];

    return InsetGroup(children: rows);
  }
}

class _WorkingLine extends StatelessWidget {
  const _WorkingLine({
    required this.label,
    required this.amountPaise,
    required this.tone,
    this.emphasized = false,
  });

  final String label;
  final int amountPaise;
  final MoneyTone tone;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.screen,
        vertical: Space.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: emphasized ? type.bodyStrong : type.body),
          ),
          const SizedBox(width: Space.md),
          Money(
            amountPaise,
            role: emphasized ? MoneyRole.bodyStrong : MoneyRole.body,
            tone: tone,
            signed: amountPaise != 0,
          ),
        ],
      ),
    );
  }
}
