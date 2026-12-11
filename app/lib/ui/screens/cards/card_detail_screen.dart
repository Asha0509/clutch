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
import 'spent_so_far_sheet.dart';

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
    ref.invalidate(spendPeriodsProvider(widget.cardId));
    ref.invalidate(cardDetailProvider(widget.cardId));
    ref.invalidate(closestRewardsProvider);
  }

  Future<void> _openSpentSoFar(UserCard card, List<SpendPeriod> periods) async {
    final repo = ref.read(clutchRepositoryProvider);
    final changed = await showSpentSoFarSheet(
      context,
      cardId: card.id,
      cardLabel: card.label,
      periods: periods,
      onSavePeriod: repo.setSpentSoFar,
    );
    if (changed && mounted) {
      ref.invalidate(spendPeriodsProvider(widget.cardId));
      ref.invalidate(cardDetailProvider(widget.cardId));
      ref.invalidate(closestRewardsProvider);
    }
  }

  Future<void> _openEditCard(CardDetail detail) async {
    final repo = ref.read(clutchRepositoryProvider);
    int? currentLimitPaise;
    try {
      currentLimitPaise = await repo.creditLimit(detail.card.id);
    } catch (_) {
      currentLimitPaise = null;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _EditCardSheet(
        card: detail.card,
        asksRenewalMonth: detail.asksRenewalMonth,
        annualFeePaise: detail.annualFeePaise,
        initialCreditLimitPaise: currentLimitPaise,
        onSave: _updateCard,
        onSaveCreditLimit: (paise) async {
          await repo.setCreditLimit(detail.card.id, paise);
          ref.invalidate(alertsProvider);
        },
      ),
    );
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

    final loadedDetail = detailAsync.value;
    final loadedCard = loadedDetail?.card;

    return Scaffold(
      appBar: AppBar(
        title: Text(loadedCard?.label ?? 'Card'),
        actions: [
          if (loadedDetail != null)
            IconButton(
              onPressed: () => _openEditCard(loadedDetail),
              tooltip: 'Edit card',
              icon: const Icon(ClutchIcons.edit),
            ),
        ],
      ),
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
          final spendPeriods =
              ref.watch(spendPeriodsProvider(widget.cardId)).value ??
              const <SpendPeriod>[];
          final claimSoon = detail.claimSoon;
          final useMost = detail.useMost;

          final heroBg = ClutchColors.light.primary;
          final heroInk = ClutchColors.light.onPrimary;
          final heroMuted = ClutchColors.light.onPrimary.withValues(
            alpha: 0.72,
          );
          final heroPositive = ClutchColors.dark.positive;
          final heroBorder = ClutchColors.light.onPrimary.withValues(
            alpha: 0.14,
          );

          return RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.lightImpact();
              ref.invalidate(cardDetailProvider(widget.cardId));
              ref.invalidate(cardConditionsProvider(card.catalogueCardId));
              ref.invalidate(spendPeriodsProvider(widget.cardId));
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
                              detail.pointsValuePaise != null ||
                              detail.pointsExpiryMonths != null) ...[
                            const SizedBox(height: Space.md),
                            Divider(color: heroBorder, height: 1),
                            const SizedBox(height: Space.tight),
                            if (detail.estimatedPoints != null ||
                                detail.statementPoints != null ||
                                detail.pointsValuePaise != null)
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Value',
                                          style: type.caption.copyWith(
                                            color: heroMuted,
                                          ),
                                        ),
                                        const SizedBox(height: Space.xxs),
                                        Text(
                                          formatRupees(
                                            detail.pointsValuePaise!,
                                          ),
                                          style: type.bodyStrong.copyWith(
                                            color: heroPositive,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            if (detail.pointsExpiryMonths != null) ...[
                              if (detail.estimatedPoints != null ||
                                  detail.statementPoints != null ||
                                  detail.pointsValuePaise != null)
                                const SizedBox(height: Space.xs),
                              Text(
                                detail.pointsExpiryMonths == 0
                                    ? "Points don't expire while the card is active"
                                    : "Points last ${detail.pointsExpiryMonths} months from the day they're credited",
                                style: type.caption.copyWith(color: heroMuted),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.md),
                if (detail.accuracy != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.tight,
                    ),
                    child: Text('Accuracy', style: type.section),
                  ),
                  _PointsAccuracyCard(accuracy: detail.accuracy!),
                  const SizedBox(height: Space.md),
                ],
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Milestones', style: type.section),
                        ),
                        if (spendPeriods.isNotEmpty)
                          TextButton(
                            onPressed: () =>
                                _openSpentSoFar(card, spendPeriods),
                            child: const Text('Update spent so far'),
                          ),
                      ],
                    ),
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
                ] else if (spendPeriods.isNotEmpty) ...[
                  const SizedBox(height: Space.section),
                  InsetGroup(
                    children: [
                      ListTile(
                        title: const Text('Update spent so far'),
                        trailing: Icon(
                          ClutchIcons.chevronRight,
                          size: Space.screen,
                          color: colors.inkSecondary,
                        ),
                        onTap: () => _openSpentSoFar(card, spendPeriods),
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
                            change.impactPaisePerYear >= 0
                                ? 'Effective ${shortDate(change.effectiveOn)} · Costs ${formatRupees(change.impactPaisePerYear)}/yr'
                                : 'Effective ${shortDate(change.effectiveOn)} · Saves ${formatRupees(change.impactPaisePerYear.abs())}/yr',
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
                if (benefit.kind == BenefitKind.insurance) ...[
                  const SizedBox(height: Space.xxs),
                  Text(
                    "Cover terms are set by the insurer; check the bank's policy document.",
                    style: type.micro,
                  ),
                ],
              ],
            ),
          ),
          if (!locked &&
              benefit.entitlementCount != null &&
              (benefit.remaining ?? 0) > 0)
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

class _EditCardSheet extends StatefulWidget {
  const _EditCardSheet({
    required this.card,
    required this.onSave,
    this.asksRenewalMonth = true,
    this.annualFeePaise,
    this.initialCreditLimitPaise,
    this.onSaveCreditLimit,
  });

  final UserCard card;
  final bool asksRenewalMonth;
  final int? annualFeePaise;
  final int? initialCreditLimitPaise;
  final Future<void> Function(UserCard updated) onSave;
  final Future<void> Function(int? limitPaise)? onSaveCreditLimit;

  @override
  State<_EditCardSheet> createState() => _EditCardSheetState();
}

class _EditCardSheetState extends State<_EditCardSheet> {
  static const _months = [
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

  late final TextEditingController _last4 = TextEditingController(
    text: widget.card.last4,
  );
  late final TextEditingController _points = TextEditingController(
    text: widget.card.pointsBalance?.toString() ?? '',
  );
  late final TextEditingController _creditLimit = TextEditingController(
    text: widget.initialCreditLimitPaise != null
        ? '${widget.initialCreditLimitPaise! ~/ 100}'
        : '',
  );
  late CardNetwork _network = widget.card.network;
  late bool _paysInFull = widget.card.paysInFull;
  late int _billingDay = widget.card.billingDay.clamp(1, 31);
  late int _dueDay = widget.card.dueDay.clamp(1, 31);
  late int _anniversaryMonth = widget.card.anniversaryMonth.clamp(1, 12);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _last4.dispose();
    _points.dispose();
    _creditLimit.dispose();
    super.dispose();
  }

  String _networkLabel(CardNetwork n) => switch (n) {
    CardNetwork.visa => 'Visa',
    CardNetwork.mastercard => 'Mastercard',
    CardNetwork.rupay => 'RuPay',
    CardNetwork.amex => 'Amex',
    CardNetwork.diners => 'Diners',
  };

  Future<void> _submit() async {
    final digits = _last4.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 4) {
      setState(() => _error = 'Enter the last 4 digits on your card.');
      return;
    }
    final ptsText = _points.text.trim();
    final pts = ptsText.isEmpty ? null : int.tryParse(ptsText);
    if (ptsText.isNotEmpty && (pts == null || pts < 0)) {
      setState(() => _error = 'Points balance must be a whole number.');
      return;
    }
    final limitText = _creditLimit.text.trim();
    final limitRupees = limitText.isEmpty ? null : int.tryParse(limitText);
    if (limitText.isNotEmpty && (limitRupees == null || limitRupees < 0)) {
      setState(() => _error = 'Credit limit must be a whole number in rupees.');
      return;
    }
    final limitPaise = limitRupees == null ? null : rupees(limitRupees);
    setState(() {
      _saving = true;
      _error = null;
    });
    final c = widget.card;
    try {
      await widget.onSave(
        UserCard(
          id: c.id,
          catalogueCardId: c.catalogueCardId,
          bank: c.bank,
          name: c.name,
          last4: digits,
          network: _network,
          billingDay: _billingDay,
          dueDay: _dueDay,
          anniversaryMonth: _anniversaryMonth,
          isDefault: c.isDefault,
          paysInFull: _paysInFull,
          pointsBalance: pts,
          upiLinked: _network == CardNetwork.rupay && c.upiLinked,
          conditionsOff: c.conditionsOff,
        ),
      );
      if (widget.onSaveCreditLimit != null) {
        await widget.onSaveCreditLimit!(limitPaise);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message?.toString() ?? 'Could not save credit limit.';
      });
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not update card. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Edit card', style: type.title)),
                IconButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _last4,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: const InputDecoration(labelText: 'Last 4 digits'),
            ),
            const SizedBox(height: Space.item),
            DropdownButtonFormField<CardNetwork>(
              initialValue: _network,
              decoration: const InputDecoration(labelText: 'Card network'),
              items: [
                for (final n in CardNetwork.values)
                  DropdownMenuItem(value: n, child: Text(_networkLabel(n))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _network = v);
              },
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _points,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Reward points balance (optional)',
                hintText: 'Leave blank if cashback card',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _creditLimit,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Credit limit (₹, optional)',
                prefixText: '₹ ',
                helperText: 'From your statement or bank app. Used to warn you when a lot of the limit is in use.',
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: Space.tight),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pay statement in full each month'),
              value: _paysInFull,
              onChanged: (v) => setState(() => _paysInFull = v),
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _billingDay,
                    decoration: const InputDecoration(labelText: 'Billing day'),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('$d')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _billingDay = v);
                    },
                  ),
                ),
                const SizedBox(width: Space.item),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _dueDay,
                    decoration: const InputDecoration(labelText: 'Due day'),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('$d')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _dueDay = v);
                    },
                  ),
                ),
              ],
            ),
            if (widget.asksRenewalMonth) ...[
              const SizedBox(height: Space.item),
              DropdownButtonFormField<int>(
                initialValue: _anniversaryMonth,
                decoration: InputDecoration(
                  labelText: (widget.annualFeePaise ?? -1) == 0
                      ? 'Month you got the card'
                      : 'Renewal month',
                ),
                items: [
                  for (var i = 0; i < _months.length; i++)
                    DropdownMenuItem(value: i + 1, child: Text(_months[i])),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _anniversaryMonth = v);
                },
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: context.colors.negative),
              ),
            ],
            const SizedBox(height: Space.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointsAccuracyCard extends StatelessWidget {
  const _PointsAccuracyCard({required this.accuracy});

  final PointsAccuracy accuracy;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final bp = accuracy.errorBp;

    return InsetGroup(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (bp == 0) ...[
              Text(
                'Clutch matched your statements exactly',
                style: type.bodyStrong,
              ),
              const SizedBox(height: Space.tight),
            ] else if (bp != null) ...[
              Text(
                "Clutch's estimate was ${(bp / 100).toStringAsFixed(1)}% off your statements",
                style: type.bodyStrong,
              ),
              const SizedBox(height: Space.tight),
            ],
            for (var i = 0; i < accuracy.cycles.length; i++) ...[
              if (i > 0) const SizedBox(height: Space.xs),
              Text(
                '${shortDate(accuracy.cycles[i].from)} – ${shortDate(accuracy.cycles[i].to)} · '
                'predicted ${accuracy.cycles[i].predictedPoints} · '
                'statement ${accuracy.cycles[i].statementPoints}',
                style: type.body,
              ),
            ],
            const SizedBox(height: Space.item),
            Text(
              'Based on the change in your statement points balance. Months where the balance fell are skipped. Redemptions and bonus points can affect the result.',
              style: type.caption,
            ),
          ],
        ),
      ],
    );
  }
}
