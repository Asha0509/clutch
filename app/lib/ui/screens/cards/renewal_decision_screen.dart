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

/// Renewal decision screen: shows a card's renewal/waiver progress from the
/// repository and plain, non-salesy options (keep, waive, or close).
class RenewalDecisionScreen extends ConsumerStatefulWidget {
  const RenewalDecisionScreen({super.key, required this.cardId});

  final String cardId;

  @override
  ConsumerState<RenewalDecisionScreen> createState() =>
      _RenewalDecisionScreenState();
}

class _RenewalDecisionScreenState extends ConsumerState<RenewalDecisionScreen> {
  List<MilestoneStatus> _milestones = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final items = await ref
          .read(clutchRepositoryProvider)
          .milestones(widget.cardId);
      if (!mounted) return;
      setState(() {
        _milestones = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];
    final card = cards.where((c) => c.id == widget.cardId).firstOrNull;
    final detail = ref.watch(cardDetailProvider(widget.cardId)).value;
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final annualFeePaise = detail?.annualFeePaise;
    final feeDueOn = detail?.feeDueOn;
    final hasFee = annualFeePaise != null && annualFeePaise > 0;
    final renewalSentence = [
      if (hasFee) 'Annual fee ${formatRupees(annualFeePaise)}',
      if (feeDueOn != null)
        '${hasFee ? 'due' : 'Due'} ${shortDate(feeDueOn)}'
      else if (card != null)
        '${hasFee ? 'renews' : 'Renews'} in ${_monthName(card.anniversaryMonth)}',
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('Renewal decision')),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          if (card != null)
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
      ),
    );
  }
}
