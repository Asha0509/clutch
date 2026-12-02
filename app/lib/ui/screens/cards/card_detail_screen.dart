import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Card detail screen: billing/due schedule, default & RuPay UPI toggles,
/// milestone progress, monthly/category caps, renewal check, and remove.
class CardDetailScreen extends ConsumerStatefulWidget {
  const CardDetailScreen({super.key, required this.cardId, this.onNavigate});

  final String cardId;
  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  List<MilestoneStatus> _milestones = const [];
  List<CapStatus> _caps = const [];
  bool _loadingDetails = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadDetails);
  }

  Future<void> _loadDetails() async {
    final repo = ref.read(clutchRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.milestones(widget.cardId),
        repo.caps(widget.cardId),
      ]);
      if (!mounted) return;
      setState(() {
        _milestones = results[0] as List<MilestoneStatus>;
        _caps = results[1] as List<CapStatus>;
        _loadingDetails = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingDetails = false);
    }
  }

  Future<void> _updateCard(UserCard updated) async {
    await ref.read(clutchRepositoryProvider).saveCard(updated);
  }

  Future<void> _removeCard(UserCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${card.label}?'),
        content: const Text(
          'Clutch will stop suggesting this card and tracking its caps.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(clutchRepositoryProvider).removeCard(card.id);
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  void _openRenewal(BuildContext context, String cardId) {
    final loc = Routes.renewal(cardId);
    if (widget.onNavigate != null) {
      widget.onNavigate!(loc);
      return;
    }
    context.push(loc);
  }

  String _networkLabel(CardNetwork n) => switch (n) {
    CardNetwork.visa => 'Visa',
    CardNetwork.mastercard => 'Mastercard',
    CardNetwork.rupay => 'RuPay',
    CardNetwork.amex => 'Amex',
    CardNetwork.diners => 'Diners',
  };

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(cardsProvider);
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;

    final card = cardsAsync.value
        ?.where((c) => c.id == widget.cardId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(card?.label ?? 'Card')),
      body: card == null
          ? Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Text(
                cardsAsync.isLoading ? 'Loading card…' : 'Card not found.',
                style: type.body,
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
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
                                  borderRadius: BorderRadius.circular(
                                    Radii.full,
                                  ),
                                ),
                              ),
                              const SizedBox(width: Space.item),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    text: card.label,
                                    style: type.title,
                                    children: [
                                      TextSpan(
                                        text: ' · ${card.last4}',
                                        style: type.body.copyWith(
                                          color: colors.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: Space.md),
                          Row(
                            children: [
                              Expanded(
                                child: _MetaPair(
                                  label: 'Billing day',
                                  value: '${card.billingDay}',
                                ),
                              ),
                              Expanded(
                                child: _MetaPair(
                                  label: 'Due day',
                                  value: '${card.dueDay}',
                                ),
                              ),
                              Expanded(
                                child: _MetaPair(
                                  label: 'Network',
                                  value: _networkLabel(card.network),
                                ),
                              ),
                            ],
                          ),
                          if (card.pointsBalance != null) ...[
                            const SizedBox(height: Space.md),
                            const Divider(),
                            const SizedBox(height: Space.tight),
                            _MetaPair(
                              label: 'Reward points (last statement)',
                              value: '${card.pointsBalance} pts',
                            ),
                          ],
                          // TODO(issue #6): Show spent this cycle, due amount,
                          // and rupee value of points from cardCycle(cardId).
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.lg),
                const Divider(),
                SwitchListTile(
                  title: const Text('Default card'),
                  subtitle: const Text('Baseline for savings comparisons'),
                  value: card.isDefault,
                  onChanged: (v) => _updateCard(
                    UserCard(
                      id: card.id,
                      catalogueCardId: card.catalogueCardId,
                      bank: card.bank,
                      name: card.name,
                      last4: card.last4,
                      network: card.network,
                      billingDay: card.billingDay,
                      dueDay: card.dueDay,
                      anniversaryMonth: card.anniversaryMonth,
                      isDefault: v,
                      paysInFull: card.paysInFull,
                      pointsBalance: card.pointsBalance,
                      upiLinked: card.upiLinked,
                    ),
                  ),
                ),
                if (card.network == CardNetwork.rupay) ...[
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Linked to a UPI app'),
                    subtitle: const Text(
                      'Allows merchant UPI QR recommendations on this card',
                    ),
                    value: card.upiLinked,
                    onChanged: (v) => _updateCard(
                      UserCard(
                        id: card.id,
                        catalogueCardId: card.catalogueCardId,
                        bank: card.bank,
                        name: card.name,
                        last4: card.last4,
                        network: card.network,
                        billingDay: card.billingDay,
                        dueDay: card.dueDay,
                        anniversaryMonth: card.anniversaryMonth,
                        isDefault: card.isDefault,
                        paysInFull: card.paysInFull,
                        pointsBalance: card.pointsBalance,
                        upiLinked: v,
                      ),
                    ),
                  ),
                ],
                const Divider(),
                if (!_loadingDetails && _milestones.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Text('Milestones', style: type.section),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Column(
                      children: [
                        for (final m in _milestones)
                          ProgressLine.fromMilestone(m, now: now),
                      ],
                    ),
                  ),
                ],
                if (!_loadingDetails && _caps.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Text('Reward caps', style: type.section),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                    ),
                    child: Column(
                      children: [
                        for (final cap in _caps)
                          ProgressLine(
                            label: cap.label,
                            rightLabel:
                                '${formatRupees(cap.usedPaise)} / ${formatRupees(cap.limitPaise)}',
                            progress: cap.limitPaise == 0
                                ? 0
                                : cap.usedPaise / cap.limitPaise,
                            caption: 'Resets ${shortDate(cap.resetsOn)}',
                            onTrack: cap.usedPaise < cap.limitPaise,
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: Space.section),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Benefits & perks', style: type.section),
                      const SizedBox(height: Space.xs),
                      // TODO(issue #6): Populate benefits you hold, claim soon,
                      // and you'd use most from cardBenefits(cardId).
                      Text(
                        'Lounge visits, dining, fuel waiver, claim-soon perks '
                        'and benefits ranked by your spending will appear here.',
                        style: type.caption,
                      ),
                      const SizedBox(height: Space.md),
                      Text('Statements & rule changes', style: type.section),
                      const SizedBox(height: Space.xs),
                      // TODO(issue #6): Populate statement history and card
                      // rule changes from cardStatements() & cardRuleChanges().
                      Text(
                        'Import a statement PDF or enable bank SMS to track '
                        'billing cycles, due amounts and bank rule changes.',
                        style: type.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.section),
                const Divider(),
                ListTile(
                  title: const Text('Annual fee & renewal decision'),
                  subtitle: const Text(
                    'Check whether this card is worth keeping this year',
                  ),
                  trailing: Icon(
                    ClutchIcons.chevronRight,
                    size: Space.screen,
                    color: colors.inkSecondary,
                  ),
                  onTap: () => _openRenewal(context, card.id),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => _removeCard(card),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.negative,
                      ),
                      child: const Text('Remove card'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _MetaPair extends StatelessWidget {
  const _MetaPair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: type.caption),
        const SizedBox(height: Space.xxs),
        Text(value, style: type.bodyStrong),
      ],
    );
  }
}
