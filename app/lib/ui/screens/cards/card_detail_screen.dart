import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// SPEC §5 Card detail screen powered by [ClutchRepository.watchCardDetail]:
/// due amount & date, billing cycle & spend, statements, estimated + statement
/// points & ₹ value, milestones & fee waiver, caps, benefits (claim soon &
/// use most with [ClutchRepository.logBenefitUse]), annual fee, and rule changes.
class CardDetailScreen extends ConsumerStatefulWidget {
  const CardDetailScreen({super.key, required this.cardId, this.onNavigate});

  final String cardId;
  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  Future<void> _updateCard(UserCard updated) async {
    await ref.read(clutchRepositoryProvider).saveCard(updated);
  }

  Future<void> _logBenefit(Benefit b) async {
    await ref.read(clutchRepositoryProvider).logBenefitUse(b.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Logged 1 use of ${b.title}.')));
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

  void _push(BuildContext context, String location) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(location);
      return;
    }
    context.push(location);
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
    final detailAsync = ref.watch(cardDetailProvider(widget.cardId));
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: Text(detailAsync.value?.card.label ?? 'Card')),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(Space.screen),
          child: Text('Card not found.', style: type.body),
        ),
        data: (detail) {
          final card = detail.card;
          final conditions =
              ref.watch(cardConditionsProvider(card.catalogueCardId)).value ??
              const <CardCondition>[];
          final claimSoon = detail.claimSoon;
          final useMost = detail.useMost;

          const heroBg = Color(0xFF15213D);
          const heroInk = Color(0xFFFFFFFF);
          const heroMuted = Color(0xFFA9B7D0);
          const heroPositive = Color(0xFF34D399);
          const heroBorder = Color(0x24FFFFFF);

          return RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.lightImpact();
              ref.invalidate(cardDetailProvider(widget.cardId));
              ref.invalidate(cardConditionsProvider(card.catalogueCardId));
            },
            child: ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: heroBg,
                      borderRadius: BorderRadius.circular(Radii.surface),
                      border: Border.all(
                        color: heroBorder,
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
                                    style: type.title.copyWith(color: heroInk),
                                    children: [
                                      TextSpan(
                                        text: ' · ${card.last4}',
                                        style: type.body.copyWith(
                                          color: heroMuted,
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Due ${shortDate(detail.nextDueDate)}',
                                      style: type.caption.copyWith(
                                        color: heroMuted,
                                      ),
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    if (detail.duePaise != null)
                                      Text(
                                        formatRupees(detail.duePaise!),
                                        style: type.bodyStrong.copyWith(
                                          color: heroInk,
                                        ),
                                      )
                                    else
                                      Text(
                                        '—',
                                        style: type.bodyStrong.copyWith(
                                          color: heroInk,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Spent this cycle',
                                      style: type.caption.copyWith(
                                        color: heroMuted,
                                      ),
                                    ),
                                    const SizedBox(height: Space.xxs),
                                    Text(
                                      formatRupees(detail.spentThisCyclePaise),
                                      style: type.bodyStrong.copyWith(
                                        color: heroInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: Space.md),
                          Row(
                            children: [
                              Expanded(
                                child: _MetaPair(
                                  label: 'Billing cycle',
                                  value:
                                      '${shortDate(detail.cycleStart)}–${shortDate(detail.cycleEnd)}',
                                  labelColor: heroMuted,
                                  valueColor: heroInk,
                                ),
                              ),
                              Expanded(
                                child: _MetaPair(
                                  label: 'Network',
                                  value: _networkLabel(card.network),
                                  labelColor: heroMuted,
                                  valueColor: heroInk,
                                ),
                              ),
                            ],
                          ),
                          if (detail.estimatedPoints != null ||
                              detail.statementPoints != null ||
                              detail.pointsValuePaise != null) ...[
                            const SizedBox(height: Space.md),
                            const Divider(color: heroBorder, height: 1),
                            const SizedBox(height: Space.tight),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetaPair(
                                    label: 'Reward points',
                                    value: [
                                      if (detail.estimatedPoints != null)
                                        '${detail.estimatedPoints} est.',
                                      if (detail.statementPoints != null)
                                        '${detail.statementPoints} stmt',
                                    ].join(' · '),
                                    labelColor: heroMuted,
                                    valueColor: heroInk,
                                  ),
                                ),
                                if (detail.pointsValuePaise != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Value',
                                        style: type.caption.copyWith(
                                          color: heroMuted,
                                        ),
                                      ),
                                      const SizedBox(height: Space.xxs),
                                      Text(
                                        formatRupees(detail.pointsValuePaise!),
                                        style: type.bodyStrong.copyWith(
                                          color: heroPositive,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.md),
                if (!detail.rulesKnown) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: InsetGroup(
                      children: [
                        ListTile(
                          title: Text(
                            'Rewards not in Clutch yet',
                            style: type.bodyStrong,
                          ),
                          subtitle: const Text(
                            'Share the debug report so we can add this card.',
                          ),
                          trailing: Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                          onTap: () => _push(context, Routes.settings),
                        ),
                      ],
                    ),
                  ),
                ],
                InsetGroup(
                  children: [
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
                          conditionsOff: card.conditionsOff,
                        ),
                      ),
                    ),
                    if (card.network == CardNetwork.rupay)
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
                            conditionsOff: card.conditionsOff,
                          ),
                        ),
                      ),
                    for (final condition in conditions)
                      SwitchListTile(
                        title: Text(condition.label),
                        value: !card.conditionsOff.contains(condition.id),
                        onChanged: (on) {
                          final nextOff = {...card.conditionsOff};
                          if (on) {
                            nextOff.remove(condition.id);
                          } else {
                            nextOff.add(condition.id);
                          }
                          _updateCard(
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
                              upiLinked: card.upiLinked,
                              conditionsOff: Set.unmodifiable(nextOff),
                            ),
                          );
                        },
                      ),
                  ],
                ),
                if (detail.milestones.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Milestones', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                          vertical: Space.xs,
                        ),
                        child: Column(
                          children: [
                            for (final m in detail.milestones)
                              ProgressLine.fromMilestone(m, now: now),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                if (detail.caps.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Reward caps', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.screen,
                          vertical: Space.xs,
                        ),
                        child: Column(
                          children: [
                            for (final cap in detail.caps)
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
                  ),
                ],
                if (claimSoon.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Claim soon', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      for (final b in claimSoon)
                        _BenefitRow(benefit: b, onLogUse: () => _logBenefit(b)),
                    ],
                  ),
                ],
                if (useMost.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text("Benefits you'd use most", style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      for (final b in useMost)
                        _BenefitRow(benefit: b, onLogUse: () => _logBenefit(b)),
                    ],
                  ),
                ],
                if (detail.statements.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Statements', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      for (final s in detail.statements)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.screen,
                            vertical: Space.item,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Statement ${shortDate(s.statementDate)}',
                                      style: type.bodyStrong,
                                    ),
                                    Text(
                                      s.paidOn != null
                                          ? 'Paid ${shortDate(s.paidOn!)}'
                                          : 'Due ${shortDate(s.dueDate)}',
                                      style: type.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Money(
                                s.totalDuePaise,
                                role: MoneyRole.bodyStrong,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                if (detail.changes.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Rule changes', style: type.section),
                  ),
                  InsetGroup(
                    children: [
                      for (final change in detail.changes)
                        ListTile(
                          title: Text(change.headline, style: type.bodyStrong),
                          subtitle: Text(
                            'Effective ${shortDate(change.effectiveOn)} · ${formatRupees(change.impactPaisePerYear)}/yr',
                            style: type.caption,
                          ),
                          trailing: Icon(
                            ClutchIcons.chevronRight,
                            size: Space.screen,
                            color: colors.inkSecondary,
                          ),
                          onTap: () =>
                              _push(context, Routes.bankChange(change.id)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: Space.section),
                InsetGroup(
                  children: [
                    ListTile(
                      title: const Text('Annual fee & renewal decision'),
                      subtitle: Text(
                        detail.annualFeePaise != null && detail.feeDueOn != null
                            ? '${formatRupees(detail.annualFeePaise!)} due ${shortDate(detail.feeDueOn!)} · Check if worth keeping'
                            : 'Check whether this card is worth keeping this year',
                      ),
                      trailing: Icon(
                        ClutchIcons.chevronRight,
                        size: Space.screen,
                        color: colors.inkSecondary,
                      ),
                      onTap: () => _push(context, Routes.renewal(card.id)),
                    ),
                  ],
                ),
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
        },
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.benefit, required this.onLogUse});

  final Benefit benefit;
  final VoidCallback onLogUse;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final locked =
        benefit.detail != null && benefit.detail!.startsWith('Unlocks after');
    final meta = <String>[
      if (benefit.remaining != null) '${benefit.remaining} left',
      if (benefit.resetsOn != null) 'resets ${shortDate(benefit.resetsOn!)}',
      if (benefit.valuePaise != null)
        'Worth ${formatRupees(benefit.valuePaise!)}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.screen,
        vertical: Space.item,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(benefit.title, style: type.bodyStrong),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: Space.xxs),
                  Text(meta, style: type.caption),
                ],
                if (benefit.detail != null) ...[
                  const SizedBox(height: Space.xxs),
                  if (locked)
                    Row(
                      children: [
                        Icon(
                          ClutchIcons.lock,
                          size: Space.md,
                          color: colors.inkSecondary,
                        ),
                        const SizedBox(width: Space.xs),
                        Expanded(
                          child: Text(benefit.detail!, style: type.caption),
                        ),
                      ],
                    )
                  else
                    Text(benefit.detail!, style: type.micro),
                ],
              ],
            ),
          ),
          if (benefit.entitlementCount != null && (benefit.remaining ?? 0) > 0)
            TextButton(onPressed: onLogUse, child: const Text('Used it')),
        ],
      ),
    );
  }
}

class _MetaPair extends StatelessWidget {
  const _MetaPair({
    required this.label,
    required this.value,
    this.labelColor,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? labelColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: labelColor != null
              ? type.caption.copyWith(color: labelColor)
              : type.caption,
        ),
        const SizedBox(height: Space.xxs),
        Text(
          value,
          style: valueColor != null
              ? type.bodyStrong.copyWith(color: valueColor)
              : type.bodyStrong,
        ),
      ],
    );
  }
}
