import 'models.dart';

enum FeedTopic { rewards, fees, lounge, offers, upiRbi, other }

/// Why a feed item is shown, strongest first.
enum FeedRelevance {
  /// Changes what this person earns or pays.
  affectsYou,

  /// About a card they hold, with no ₹ effect or one that can't be worked out.
  yourCard,

  /// Rules for everyone (RBI, UPI).
  everyone,
  notYourCard,
}

/// One bank update in the feed.
class FeedItem {
  const FeedItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.topic,
    required this.relevance,
    required this.why,
    required this.publishedOn,
    required this.sourceUrl,
    this.bank,
    this.cardIds = const [],
    this.cardLabels = const [],
    this.effectiveOn,
    this.before,
    this.after,
    this.impactPaisePerYear,
    this.change,
  });

  final String id;

  /// Null for rules that aren't one bank's (RBI, UPI).
  final String? bank;
  final String title;
  final String summary;
  final FeedTopic topic;
  final FeedRelevance relevance;

  /// "Why you see this", ready to show.
  final String why;

  /// The user's own cards this is about ([UserCard.id]) and their names.
  final List<String> cardIds;
  final List<String> cardLabels;
  final DateTime publishedOn;

  /// Null when the bank gives no start date.
  final DateTime? effectiveOn;
  final String? before;
  final String? after;
  final Uri sourceUrl;

  /// Positive: costs the user this much a year. Negative: they gain. Null: no
  /// ₹ effect can be given (a perk, or too little spending history).
  final int? impactPaisePerYear;
  int? get impactPaisePerMonth =>
      impactPaisePerYear == null ? null : impactPaisePerYear! ~/ 12;

  /// What to do about it, when the change could be priced. Open it with
  /// `bankChange(change.id)`.
  final BankChange? change;

  bool get costsMoney => (impactPaisePerYear ?? 0) > 0;
}

/// The bank updates screen.
class BankFeed {
  const BankFeed({this.forYou = const [], this.latest = const []});

  /// Filtered by [FeedPrefs], most relevant first.
  final List<FeedItem> forYou;

  /// Every update, newest first. Only single hidden items are left out.
  final List<FeedItem> latest;
}

/// What the user chose to see. Empty sets mean "everything".
class FeedPrefs {
  const FeedPrefs({
    this.banks = const {},
    this.mutedCardIds = const {},
    this.hiddenTopics = const {},
    this.notifyFromPaise = 0,
  });

  /// Only these banks; empty = all.
  final Set<String> banks;

  /// The user's own cards ([UserCard.id]) they don't want updates about.
  final Set<String> mutedCardIds;
  final Set<FeedTopic> hiddenTopics;

  /// The smallest ₹ effect a year worth a notification; 0 = all.
  final int notifyFromPaise;

  FeedPrefs copyWith({
    Set<String>? banks,
    Set<String>? mutedCardIds,
    Set<FeedTopic>? hiddenTopics,
    int? notifyFromPaise,
  }) => FeedPrefs(
    banks: banks ?? this.banks,
    mutedCardIds: mutedCardIds ?? this.mutedCardIds,
    hiddenTopics: hiddenTopics ?? this.hiddenTopics,
    notifyFromPaise: notifyFromPaise ?? this.notifyFromPaise,
  );
}
