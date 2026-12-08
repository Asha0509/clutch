import 'package:clutch_contract/clutch_contract.dart';

import 'periods.dart';
import 'types.dart';

/// Days of payments needed before a ₹ effect on spending is worth showing.
const _enoughDays = 30;

/// The bank updates feed for this person, from the catalogue's updates and
/// [priced] (the output of `priceChanges`, which also covers changes no update
/// was written for). [opened] counts how often they opened each topic.
BankFeed bankFeed(
  Catalogue c,
  List<BankChange> priced,
  Wallet w,
  TrackerState s,
  DateTime now, {
  FeedPrefs prefs = const FeedPrefs(),
  Set<String> hiddenIds = const {},
  Map<FeedTopic, int> opened = const {},
}) {
  final first = s.payments
      .map((p) => p.at)
      .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
  final short = first == null || daysBetween(first, now) < _enoughDays;
  final used = <String>{};
  final all = <FeedItem>[];

  FeedItem item({
    required String id,
    required String title,
    required String summary,
    required FeedTopic topic,
    required List<UserCard> held,
    required DateTime publishedOn,
    required Uri source,
    String? bank,
    DateTime? effectiveOn,
    String? before,
    String? after,
    BankChange? change,
  }) {
    final paidWithIt = held.any((card) => s.forMethod(card.id).isNotEmpty);
    // Fees are certain; an effect on spending needs some spending to go by.
    final unsure =
        change != null &&
        short &&
        (paidWithIt || change.impactPaisePerYear == 0);
    final impact = change == null || unsure ? null : change.impactPaisePerYear;
    final names = held.map((x) => x.label).join(', ');
    final relevance = held.isEmpty
        ? (bank == null ? FeedRelevance.everyone : FeedRelevance.notYourCard)
        : (impact ?? 0) != 0
        ? FeedRelevance.affectsYou
        : FeedRelevance.yourCard;
    return FeedItem(
      id: id,
      bank: bank,
      title: title,
      summary: summary,
      topic: topic,
      relevance: relevance,
      why: switch (relevance) {
        FeedRelevance.everyone => 'Applies to everyone.',
        FeedRelevance.notYourCard => 'Not one of your cards.',
        _ when unsure =>
          'You hold $names. Clutch needs about a month of your payments to work out the effect.',
        FeedRelevance.affectsYou when paidWithIt => change!.basis,
        _ when change != null && impact == 0 =>
          'You hold $names, but your recent payments are not affected.',
        _ => 'You hold $names.',
      },
      cardIds: [for (final x in held) x.id],
      cardLabels: [for (final x in held) x.label],
      publishedOn: publishedOn,
      effectiveOn: effectiveOn,
      before: before,
      after: after,
      sourceUrl: source,
      impactPaisePerYear: impact,
      change: change,
    );
  }

  for (final u in c.updates) {
    final held = [
      for (final card in w.cards)
        if (u.cardIds.isEmpty
            ? u.allCards && card.bank == u.bank
            : u.cardIds.contains(card.catalogueCardId))
          card,
    ];
    final change = priced.where((x) => x.id == u.changeId).firstOrNull;
    if (change != null) used.add(change.id);
    all.add(
      item(
        id: u.id,
        bank: u.bank,
        title: u.title,
        summary: u.summary,
        topic: u.topic,
        held: held,
        publishedOn: u.published,
        effectiveOn: u.effective,
        before: u.before,
        after: u.after,
        source: u.source.url,
        change: change,
      ),
    );
  }
  for (final ch in priced) {
    if (used.contains(ch.id)) continue;
    final held = w.cards.where((x) => x.label == ch.cardLabel).toList();
    final d = ch.diffs.firstOrNull;
    all.add(
      item(
        id: ch.id,
        bank: held.firstOrNull?.bank,
        title: ch.headline,
        summary: [
          for (final x in ch.diffs) '${x.label}: ${x.before} → ${x.after}',
        ].join('. '),
        topic: FeedTopic.rewards,
        held: held,
        publishedOn: ch.verifiedAt,
        effectiveOn: ch.effectiveOn,
        before: ch.diffs.length == 1 ? d?.before : null,
        after: ch.diffs.length == 1 ? d?.after : null,
        source: ch.sourceUrl,
        change: ch,
      ),
    );
  }

  final visible = [
    for (final x in all)
      if (!hiddenIds.contains(x.id)) x,
  ];
  bool wanted(FeedItem x) {
    // Money lost on a card they hold is never filtered out, only hidden by hand.
    if (x.costsMoney) return true;
    if (prefs.hiddenTopics.contains(x.topic)) return false;
    if (x.bank != null &&
        prefs.banks.isNotEmpty &&
        !prefs.banks.contains(x.bank)) {
      return false;
    }
    return x.cardIds.isEmpty || !x.cardIds.every(prefs.mutedCardIds.contains);
  }

  // Starting soon first, then those without a date, then those long in force.
  int wait(FeedItem x) {
    final e = x.effectiveOn;
    if (e == null) return 400;
    final d = daysBetween(dateOnly(now), dateOnly(e));
    return d >= 0 ? d : 400 - d;
  }

  int newest(FeedItem a, FeedItem b) {
    final byDate = b.publishedOn.compareTo(a.publishedOn);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  return BankFeed(
    forYou: visible.where(wanted).toList()
      ..sort((a, b) {
        for (final d in [
          a.relevance.index - b.relevance.index,
          (b.impactPaisePerYear ?? 0).abs() - (a.impactPaisePerYear ?? 0).abs(),
          (opened[b.topic] ?? 0) - (opened[a.topic] ?? 0),
          wait(a) - wait(b),
        ]) {
          if (d != 0) return d;
        }
        return newest(a, b);
      }),
    latest: visible..sort(newest),
  );
}
