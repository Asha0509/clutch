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
import '../alerts/bank_change_screen.dart';

/// Bank, RBI and UPI updates feed ("For you" and "Latest") with Customise sheet.
class BankUpdatesScreen extends ConsumerStatefulWidget {
  const BankUpdatesScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<BankUpdatesScreen> createState() => _BankUpdatesScreenState();
}

class _BankUpdatesScreenState extends ConsumerState<BankUpdatesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  String? _selectedBank; // null = all, '' = RBI / UPI, else bank name

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _openItem(FeedItem item) async {
    final hidden = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            BankUpdateDetailScreen(item: item, onNavigate: widget.onNavigate),
      ),
    );
    if (hidden == true && mounted) {
      final repo = ref.read(clutchRepositoryProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Hidden from Bank updates.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              repo.hideFeedItem(item.id, hidden: false);
            },
          ),
        ),
      );
    }
  }

  Future<void> _openCustomise() async {
    final repo = ref.read(clutchRepositoryProvider);
    final prefs = await ref.read(feedPrefsProvider.future);
    final banks = await ref.read(feedBanksProvider.future);
    final cards =
        ref.read(cardsProvider).value ?? await repo.watchCards().first;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FeedCustomiseSheet(
        initialPrefs: prefs,
        banks: banks,
        cards: cards,
        onSave: (next) async {
          await repo.setFeedPrefs(next);
          ref.invalidate(feedPrefsProvider);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(bankFeedProvider);
    final banks = ref.watch(feedBanksProvider).value ?? const <String>[];
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank updates'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.tight),
            child: TextButton(
              onPressed: _openCustomise,
              child: const Text('Customise'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'For you'),
            Tab(text: 'Latest'),
          ],
        ),
      ),
      body: feedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(Space.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Could not load bank updates', style: type.bodyStrong),
              const SizedBox(height: Space.tight),
              OutlinedButton(
                onPressed: () => ref.invalidate(bankFeedProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        data: (feed) => TabBarView(
          controller: _tabs,
          children: [
            _buildForYouTab(feed.forYou, now, colors, type),
            _buildLatestTab(feed.latest, banks, now, colors, type),
          ],
        ),
      ),
    );
  }

  Widget _buildForYouTab(
    List<FeedItem> items,
    DateTime now,
    ClutchColors colors,
    ClutchType type,
  ) {
    if (items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          InsetGroup(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No updates for your cards right now',
                    style: type.bodyStrong,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    'You can still browse all recent bank, RBI and UPI announcements in Latest.',
                    style: type.caption,
                  ),
                  const SizedBox(height: Space.md),
                  OutlinedButton(
                    onPressed: () => _tabs.animateTo(1),
                    child: const Text('See Latest'),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.lightImpact();
        ref.invalidate(bankFeedProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        children: [
          InsetGroup(
            children: [
              for (final item in items)
                _FeedItemTile(
                  item: item,
                  now: now,
                  onTap: () => _openItem(item),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLatestTab(
    List<FeedItem> allLatest,
    List<String> banks,
    DateTime now,
    ClutchColors colors,
    ClutchType type,
  ) {
    final hasGeneral = allLatest.any((i) => i.bank == null);
    final filtered = _selectedBank == null
        ? allLatest
        : _selectedBank == ''
        ? allLatest.where((i) => i.bank == null).toList()
        : allLatest.where((i) => i.bank == _selectedBank).toList();

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.lightImpact();
        ref.invalidate(bankFeedProvider);
      },
      child: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          if (banks.isNotEmpty || hasGeneral)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.screen,
                vertical: Space.xs,
              ),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedBank == null,
                    onSelected: (_) => setState(() => _selectedBank = null),
                  ),
                  if (hasGeneral) ...[
                    const SizedBox(width: Space.xs),
                    ChoiceChip(
                      label: const Text('RBI / UPI'),
                      selected: _selectedBank == '',
                      onSelected: (_) => setState(() => _selectedBank = ''),
                    ),
                  ],
                  for (final b in banks) ...[
                    const SizedBox(width: Space.xs),
                    ChoiceChip(
                      label: Text(b),
                      selected: _selectedBank == b,
                      onSelected: (_) => setState(() => _selectedBank = b),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: Space.tight),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Text(
                'No updates for this filter.',
                style: type.body.copyWith(color: colors.inkSecondary),
              ),
            )
          else
            InsetGroup(
              children: [
                for (final item in filtered)
                  _FeedItemTile(
                    item: item,
                    now: now,
                    onTap: () => _openItem(item),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FeedItemTile extends StatelessWidget {
  const _FeedItemTile({
    required this.item,
    required this.now,
    required this.onTap,
  });

  final FeedItem item;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final dateText = _effectiveLabel(item.effectiveOn, now);
    final impactText = _impactLine(item);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Pill(
                  text: _relevanceLabel(item.relevance),
                  bg: item.relevance == FeedRelevance.affectsYou
                      ? colors.primary.withValues(alpha: 0.12)
                      : colors.surfaceMuted,
                  fg: item.relevance == FeedRelevance.affectsYou
                      ? colors.primary
                      : colors.inkSecondary,
                ),
                Text(
                  [
                    item.bank ?? 'RBI / UPI',
                    _topicLabel(item.topic),
                    ?dateText,
                  ].join(' · '),
                  style: type.caption,
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(item.title, style: type.bodyStrong),
            if (impactText != null) ...[
              const SizedBox(height: Space.xs),
              Text(
                impactText,
                style: type.bodyStrong.copyWith(
                  color: item.costsMoney ? colors.negative : colors.positive,
                ),
              ),
            ],
            if (item.why.isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              Text('Why you see this', style: type.micro),
              Text(item.why, style: type.caption),
            ],
          ],
        ),
      ),
    );
  }
}

/// Detail screen for a single [FeedItem]. Calls [ClutchRepository.feedItemOpened]
/// once on mount.
class BankUpdateDetailScreen extends ConsumerStatefulWidget {
  const BankUpdateDetailScreen({
    super.key,
    required this.item,
    this.onNavigate,
  });

  final FeedItem item;
  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<BankUpdateDetailScreen> createState() =>
      _BankUpdateDetailScreenState();
}

class _BankUpdateDetailScreenState
    extends ConsumerState<BankUpdateDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(clutchRepositoryProvider).feedItemOpened(widget.item),
    );
  }

  Future<void> _hide() async {
    await ref
        .read(clutchRepositoryProvider)
        .hideFeedItem(widget.item.id, hidden: true);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _openChange(BankChange change) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(Routes.bankChange(change.id));
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(Routes.bankChange(change.id));
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BankChangeScreen(changeId: change.id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final dateText = _effectiveLabel(item.effectiveOn, now);
    final impactText = _impactLine(item);

    return Scaffold(
      appBar: AppBar(title: Text(item.bank ?? 'RBI / UPI')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.tight,
          Space.screen,
          Space.xl,
        ),
        children: [
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Pill(
                text: _relevanceLabel(item.relevance),
                bg: item.relevance == FeedRelevance.affectsYou
                    ? colors.primary.withValues(alpha: 0.12)
                    : colors.surfaceMuted,
                fg: item.relevance == FeedRelevance.affectsYou
                    ? colors.primary
                    : colors.inkSecondary,
              ),
              Text(
                [_topicLabel(item.topic), ?dateText].join(' · '),
                style: type.caption,
              ),
            ],
          ),
          const SizedBox(height: Space.tight),
          Text(item.title, style: type.title),
          if (impactText != null) ...[
            const SizedBox(height: Space.tight),
            Text(
              impactText,
              style: type.bodyStrong.copyWith(
                color: item.costsMoney ? colors.negative : colors.positive,
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          Text(item.summary, style: type.body),
          if (item.before != null && item.after != null) ...[
            const SizedBox(height: Space.md),
            InsetGroup(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(Space.md),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Before', style: type.micro),
                    Text(item.before!, style: type.body),
                    const SizedBox(height: Space.tight),
                    Text('After', style: type.micro),
                    Text(item.after!, style: type.bodyStrong),
                  ],
                ),
              ],
            ),
          ],
          if (item.cardLabels.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            Text('Your cards affected', style: type.section),
            const SizedBox(height: Space.xs),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final label in item.cardLabels) Chip(label: Text(label)),
              ],
            ),
          ],
          if (item.why.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            Text('Why you see this', style: type.micro),
            const SizedBox(height: Space.xxs),
            Text(item.why, style: type.caption),
          ],
          const SizedBox(height: Space.lg),
          if (item.change != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _openChange(item.change!),
                child: const Text('What to do'),
              ),
            ),
            const SizedBox(height: Space.tight),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(text: item.sourceUrl.toString()),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied link: ${item.sourceUrl}')),
                );
              },
              child: const Text("Read it on the bank's site"),
            ),
          ),
          const SizedBox(height: Space.tight),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _hide,
              style: TextButton.styleFrom(foregroundColor: colors.inkSecondary),
              child: const Text("Don't show this"),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedCustomiseSheet extends StatefulWidget {
  const _FeedCustomiseSheet({
    required this.initialPrefs,
    required this.banks,
    required this.cards,
    required this.onSave,
  });

  final FeedPrefs initialPrefs;
  final List<String> banks;
  final List<UserCard> cards;
  final Future<void> Function(FeedPrefs prefs) onSave;

  @override
  State<_FeedCustomiseSheet> createState() => _FeedCustomiseSheetState();
}

class _FeedCustomiseSheetState extends State<_FeedCustomiseSheet> {
  late FeedPrefs _prefs;

  static final _notifyOptions = <(String, int)>[
    ('Any', 0),
    ('₹100', rupees(100)),
    ('₹500', rupees(500)),
    ('₹1,000', rupees(1000)),
  ];

  @override
  void initState() {
    super.initState();
    _prefs = widget.initialPrefs;
  }

  Future<void> _update(FeedPrefs next) async {
    setState(() => _prefs = next);
    await widget.onSave(next);
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Customise feed', style: type.title)),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'A change that costs you money always shows, unless you hide it yourself.',
              style: type.caption,
            ),
            if (widget.banks.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Text('Banks', style: type.section),
              const SizedBox(height: Space.xxs),
              Text('None picked means all banks.', style: type.caption),
              const SizedBox(height: Space.tight),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  for (final bank in widget.banks)
                    FilterChip(
                      label: Text(bank),
                      selected: _prefs.banks.contains(bank),
                      onSelected: (selected) {
                        final next = {..._prefs.banks};
                        if (selected) {
                          next.add(bank);
                        } else {
                          next.remove(bank);
                        }
                        _update(_prefs.copyWith(banks: Set.unmodifiable(next)));
                      },
                    ),
                ],
              ),
            ],
            if (widget.cards.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Text('My cards', style: type.section),
              for (final card in widget.cards)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${card.label} · ${card.last4}'),
                  value: !_prefs.mutedCardIds.contains(card.id),
                  onChanged: (on) {
                    final next = {..._prefs.mutedCardIds};
                    if (on) {
                      next.remove(card.id);
                    } else {
                      next.add(card.id);
                    }
                    _update(
                      _prefs.copyWith(mutedCardIds: Set.unmodifiable(next)),
                    );
                  },
                ),
            ],
            const SizedBox(height: Space.md),
            Text('Topics', style: type.section),
            for (final topic in FeedTopic.values)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_topicLabel(topic)),
                value: !_prefs.hiddenTopics.contains(topic),
                onChanged: (on) {
                  final next = {..._prefs.hiddenTopics};
                  if (on) {
                    next.remove(topic);
                  } else {
                    next.add(topic);
                  }
                  _update(
                    _prefs.copyWith(hiddenTopics: Set.unmodifiable(next)),
                  );
                },
              ),
            const SizedBox(height: Space.md),
            Text('Notify me from', style: type.section),
            const SizedBox(height: Space.xxs),
            Text('Minimum yearly ₹ effect to alert you.', style: type.caption),
            const SizedBox(height: Space.tight),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final (label, paise) in _notifyOptions)
                  ChoiceChip(
                    label: Text(label),
                    selected: _prefs.notifyFromPaise == paise,
                    onSelected: (_) =>
                        _update(_prefs.copyWith(notifyFromPaise: paise)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.tight,
        vertical: Space.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      child: Text(text, style: context.type.micro.copyWith(color: fg)),
    );
  }
}

String _topicLabel(FeedTopic t) => switch (t) {
  FeedTopic.rewards => 'Rewards',
  FeedTopic.fees => 'Fees',
  FeedTopic.lounge => 'Lounge',
  FeedTopic.offers => 'Offers',
  FeedTopic.upiRbi => 'UPI & RBI',
  FeedTopic.other => 'Other',
};

String _relevanceLabel(FeedRelevance r) => switch (r) {
  FeedRelevance.affectsYou => 'Affects you',
  FeedRelevance.yourCard => 'Your card',
  FeedRelevance.everyone => 'For everyone',
  FeedRelevance.notYourCard => 'Not your card',
};

String? _effectiveLabel(DateTime? effectiveOn, DateTime now) {
  if (effectiveOn == null) return null;
  final today = DateTime(now.year, now.month, now.day);
  final eff = DateTime(effectiveOn.year, effectiveOn.month, effectiveOn.day);
  return eff.isAfter(today)
      ? 'Starts ${shortDate(effectiveOn)}'
      : 'Started ${shortDate(effectiveOn)}';
}

String? _impactLine(FeedItem item) {
  final year = item.impactPaisePerYear;
  final month = item.impactPaisePerMonth;
  if (year == null || year == 0 || month == null) return null;
  final verb = year > 0 ? 'Costs you about' : 'Gains you about';
  return '$verb ${formatRupees(year.abs())} a year (${formatRupees(month.abs())} a month)';
}
