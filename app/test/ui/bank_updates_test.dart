import 'dart:async';

import 'package:clutch/ui/screens/insights/bank_updates_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _FeedTrackingRepo extends FakeClutchRepository {
  _FeedTrackingRepo({this.customFeed}) : super(now: fixedTestNow);

  final BankFeed? customFeed;
  final List<FeedItem> openedItems = [];
  final List<({String id, bool hidden})> hideCalls = [];
  final List<FeedPrefs> savedPrefs = [];
  FeedPrefs _prefs = const FeedPrefs();

  @override
  Stream<BankFeed> watchBankFeed() =>
      customFeed != null ? Stream.value(customFeed!) : super.watchBankFeed();

  @override
  Future<FeedPrefs> feedPrefs() async => _prefs;

  @override
  Future<void> setFeedPrefs(FeedPrefs prefs) async {
    _prefs = prefs;
    savedPrefs.add(prefs);
  }

  @override
  Future<void> hideFeedItem(String id, {bool hidden = true}) async {
    hideCalls.add((id: id, hidden: hidden));
    await super.hideFeedItem(id, hidden: hidden);
  }

  @override
  Future<void> feedItemOpened(FeedItem item) async {
    openedItems.add(item);
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets(
    'BankUpdatesScreen renders cost, gain, and no-rupee items, opens detail once, and hides with Undo',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final costItem = FeedItem(
        id: 'f-cost',
        bank: 'HDFC',
        title: 'Millennia lounge spend rule',
        summary: 'Quarterly spend required for airport lounge access.',
        topic: FeedTopic.lounge,
        relevance: FeedRelevance.affectsYou,
        why: 'You hold HDFC Millennia · 4321.',
        cardIds: const ['c1'],
        cardLabels: const ['HDFC Millennia'],
        publishedOn: DateTime(2026, 12, 1),
        effectiveOn: DateTime(2026, 12, 15),
        before: 'Free lounge access',
        after: '₹1,00,000 spend per quarter',
        sourceUrl: Uri.parse('https://hdfcbank.com/millennia'),
        impactPaisePerYear: 146000, // ₹1,460/yr -> ₹121/mo
        change: BankChange(
          id: 'hdfc-millennia-2027-01',
          cardLabel: 'HDFC Millennia',
          headline: 'Millennia lounge spend rule',
          effectiveOn: DateTime(2026, 12, 15),
          impactPaisePerYear: 146000,
          basis: 'Based on your last 90 days of spend.',
          diffs: const [],
          actions: const [],
          sourceUrl: Uri.parse('https://hdfcbank.com/millennia'),
          verifiedAt: DateTime(2026, 12, 1),
        ),
      );
      final gainItem = FeedItem(
        id: 'f-gain',
        bank: 'Axis',
        title: 'Axis ACE utility cap raised',
        summary: 'Higher monthly cashback cap on utility bills.',
        topic: FeedTopic.rewards,
        relevance: FeedRelevance.affectsYou,
        why: 'You pay utilities with Axis ACE.',
        publishedOn: DateTime(2026, 12, 1),
        effectiveOn: DateTime(2026, 12, 1),
        sourceUrl: Uri.parse('https://axisbank.com/ace'),
        impactPaisePerYear: -120000, // Gains ₹1,200/yr (₹100/mo)
      );
      final noMoneyItem = FeedItem(
        id: 'f-rbi',
        bank: null,
        title: 'RBI UPI Lite limit update',
        summary: 'UPI Lite wallet cap increased across all banks.',
        topic: FeedTopic.upiRbi,
        relevance: FeedRelevance.everyone,
        why: 'Applies to all UPI users.',
        publishedOn: DateTime(2026, 12, 2),
        sourceUrl: Uri.parse('https://rbi.org.in/upi'),
      );

      final repo = _FeedTrackingRepo(
        customFeed: BankFeed(
          forYou: [costItem, gainItem, noMoneyItem],
          latest: [noMoneyItem, costItem, gainItem],
        ),
      );

      String? navigated;
      await tester.pumpWidget(
        buildTestApp(
          repository: repo,
          child: BankUpdatesScreen(onNavigate: (loc) => navigated = loc),
        ),
      );
      await tester.pumpAndSettle();

      // Cost, gain (no minus!), and no-₹ item all render accurately.
      expect(
        find.text('Costs you about ₹1,460 a year (₹121 a month)'),
        findsOneWidget,
      );
      expect(
        find.text('Gains you about ₹1,200 a year (₹100 a month)'),
        findsOneWidget,
      );
      expect(find.textContaining('RBI / UPI'), findsOneWidget);
      expect(find.text('Affects you'), findsNWidgets(2));
      expect(find.text('For everyone'), findsOneWidget);
      expect(find.text('Why you see this'), findsNWidgets(3));
      expect(find.textContaining('Starts 15 Dec'), findsOneWidget);
      expect(find.textContaining('Started 1 Dec'), findsOneWidget);
      expect(find.textContaining('₹0'), findsNothing);

      // Open detail -> calls feedItemOpened once, shows before/after & What to do.
      await tester.tap(find.text('Millennia lounge spend rule'));
      await tester.pumpAndSettle();
      expect(repo.openedItems, hasLength(1));
      expect(repo.openedItems.single.id, 'f-cost');
      expect(find.text('Free lounge access'), findsOneWidget);
      expect(find.text('₹1,00,000 spend per quarter'), findsOneWidget);
      expect(find.text("Read it on the bank's site"), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('What to do'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('What to do'));
      expect(navigated, '/bank-change/hdfc-millennia-2027-01');

      // Hide + Undo.
      await tester.scrollUntilVisible(
        find.text("Don't show this"),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text("Don't show this"));
      await tester.pumpAndSettle();
      expect(repo.hideCalls, hasLength(1));
      expect(repo.hideCalls.single.id, 'f-cost');
      expect(repo.hideCalls.single.hidden, isTrue);

      expect(find.text('Undo'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(repo.hideCalls, hasLength(2));
      expect(repo.hideCalls.last.id, 'f-cost');
      expect(repo.hideCalls.last.hidden, isFalse);
    },
  );

  testWidgets(
    'BankUpdatesScreen Customise saves each preference and empty For you links to Latest',
    (tester) async {
      await setViewport(tester, const Size(390, 844));
      final rbiItem = FeedItem(
        id: 'f-rbi',
        bank: null,
        title: 'UPI AutoPay notice',
        summary: 'Standard reminder notice.',
        topic: FeedTopic.upiRbi,
        relevance: FeedRelevance.everyone,
        why: 'For all UPI users.',
        publishedOn: DateTime(2026, 12, 2),
        sourceUrl: Uri.parse('https://npci.org.in'),
      );
      final repo = _FeedTrackingRepo(
        customFeed: BankFeed(forYou: const [], latest: [rbiItem]),
      );

      await tester.pumpWidget(
        buildTestApp(repository: repo, child: const BankUpdatesScreen()),
      );
      await tester.pumpAndSettle();

      // Empty For you links to Latest.
      expect(find.text('No updates for your cards right now'), findsOneWidget);
      await tester.tap(find.text('See Latest'));
      await tester.pumpAndSettle();
      expect(find.text('UPI AutoPay notice'), findsOneWidget);

      // Open Customise and toggle bank, card, topic, and notify threshold.
      await tester.tap(find.text('Customise'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'A change that costs you money always shows, unless you hide it yourself.',
        ),
        findsOneWidget,
      );

      // Toggle a bank chip.
      final firstBank = (await repo.feedBanks()).first;
      await tester.tap(find.widgetWithText(FilterChip, firstBank));
      await tester.pumpAndSettle();
      expect(repo.savedPrefs.last.banks, contains(firstBank));

      // Mute a card.
      await tester.tap(find.textContaining('HDFC Millennia'));
      await tester.pumpAndSettle();
      expect(repo.savedPrefs.last.mutedCardIds, contains('c1'));

      // Hide a topic.
      await tester.scrollUntilVisible(
        find.text('Lounge'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Lounge'));
      await tester.pumpAndSettle();
      expect(repo.savedPrefs.last.hiddenTopics, contains(FeedTopic.lounge));

      // Set notify threshold to ₹500.
      await tester.scrollUntilVisible(
        find.text('₹500'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, '₹500'));
      await tester.pumpAndSettle();
      expect(repo.savedPrefs.last.notifyFromPaise, rupees(500));
    },
  );
}
