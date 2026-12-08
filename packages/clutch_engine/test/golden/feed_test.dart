import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// Same person as price_changes_test: ₹6,000 a month at Amazon on Cashback, so
// the announced 5% → 3% cut costs ₹1,460 a year.
void main() {
  final s = history([
    paid(6000, amazon, 'cb', DateTime(2026, 10, 1)),
    paid(6000, amazon, 'cb', DateTime(2026, 11, 1)),
    paid(6000, amazon, 'cb', DateTime(2026, 12, 1)),
  ]);
  final before = catalogue((j) => j['changes'] = []);

  Map<String, dynamic> update(
    String id, {
    String? bank = 'Testbank',
    String topic = 'other',
    List<String> cards = const [],
    String published = '2026-12-05',
    String? effective,
    String? changeId,
  }) => {
    'id': id,
    'bank': bank,
    'title': id,
    'summary': id,
    'topic': topic,
    'card_ids': cards,
    'published': published,
    'effective': effective,
    'change_id': changeId,
    'source': {'url': 'https://example.com/$id', 'verified_at': '2026-12-05'},
  };

  final c = catalogue(
    (j) => j['updates'] = [
      update(
        'not-mine',
        bank: 'Otherbank',
        cards: ['otherbank-flat'],
        published: '2026-12-10',
      ),
      update('upi-rule', bank: null, topic: 'upi_rbi'),
      update(
        'perk-ends',
        cards: ['testbank-cashback'],
        topic: 'offers',
        effective: '2026-12-15',
      ),
      update(
        'cut',
        cards: ['testbank-cashback'],
        topic: 'rewards',
        effective: '2027-01-01',
        changeId: 'testbank-cashback-2027-01',
      ),
      {'id': 'broken'},
    ],
  );

  BankFeed feed({
    TrackerState? state,
    FeedPrefs prefs = const FeedPrefs(),
    Set<String> hidden = const {},
    Catalogue? cat,
  }) {
    final w = Wallet(cards: [cashback()]);
    final st = state ?? s;
    final cc = cat ?? c;
    return bankFeed(
      cc,
      priceChanges(before, cc, st, w, now),
      w,
      st,
      now,
      prefs: prefs,
      hiddenIds: hidden,
    );
  }

  List<String> ids(List<FeedItem> x) => [for (final i in x) i.id];

  test('for you: what costs money, then your card, everyone, others', () {
    final f = feed();
    expect(ids(f.forYou), ['cut', 'perk-ends', 'upi-rule', 'not-mine']);
    final cut = f.forYou.first;
    expect(cut.relevance, FeedRelevance.affectsYou);
    expect(cut.impactPaisePerYear, rupees(1460));
    expect(cut.impactPaisePerMonth, 12166); // ₹1,460 / 12
    expect(cut.why, contains('about ₹6,000 a month'));
    expect(f.forYou[1].why, 'You hold Testbank Cashback.');
    expect(f.forYou[1].impactPaisePerYear, isNull);
    expect(f.forYou[2].why, 'Applies to everyone.');
    expect(f.forYou[3].why, 'Not one of your cards.');
  });

  test('latest: newest first', () {
    expect(ids(feed().latest).first, 'not-mine');
  });

  test('a hidden topic goes, but not a change that costs you money', () {
    final f = feed(
      prefs: const FeedPrefs(
        hiddenTopics: {FeedTopic.rewards, FeedTopic.offers},
        mutedCardIds: {'cb'},
        banks: {'Otherbank'},
      ),
    );
    expect(ids(f.forYou), ['cut', 'upi-rule', 'not-mine']);
    expect(f.latest, hasLength(4));
  });

  test('an item hidden by hand is gone everywhere', () {
    final f = feed(hidden: {'cut'});
    expect(ids(f.forYou), isNot(contains('cut')));
    expect(ids(f.latest), isNot(contains('cut')));
  });

  test('too little history: no ₹ effect, and it says why', () {
    final f = feed(
      state: history([paid(6000, amazon, 'cb', DateTime(2026, 12, 1))]),
    );
    final cut = f.forYou.firstWhere((x) => x.id == 'cut');
    expect(cut.impactPaisePerYear, isNull);
    expect(cut.relevance, FeedRelevance.yourCard);
    expect(cut.why, contains('about a month of your payments'));
  });

  test('a priced change without a written update still appears', () {
    final f = feed(cat: cat);
    expect(f.forYou.single.impactPaisePerYear, rupees(1460));
    expect(f.forYou.single.before, '5%');
  });

  test('minimum spend a cycle ₹10,000 → ₹5,000 is worth ₹1,095 a year', () {
    // ₹6,000 a cycle on Flat 1.5%: nothing before, 3 × ₹90 = ₹270 after.
    // ₹270 × 365/90 = ₹1,095 gained.
    final withMin = catalogue((j) {
      final flatCard =
          (j['cards'] as List).firstWhere(
                (x) => (x as Map)['id'] == 'otherbank-flat',
              )
              as Map;
      flatCard['min_cycle_spend_inr'] = 10000;
      j['changes'] = [
        {
          'id': 'flat-min',
          'card_id': 'otherbank-flat',
          'field': 'min_cycle_spend_inr',
          'from': 10000,
          'to': 5000,
          'effective': '2026-12-01',
          'summary': 'Lower minimum',
          'source': {
            'url': 'https://example.com/f',
            'verified_at': '2026-12-01',
          },
        },
      ];
    });
    final old = Catalogue(
      version: withMin.version,
      generatedAt: withMin.generatedAt,
      merchants: withMin.merchants,
      cards: withMin.cards,
    );
    final ch = priceChanges(
      old,
      withMin,
      history([
        for (final m in [10, 11, 12])
          paid(6000, grocer, 'fl', DateTime(2026, m, 1)),
      ]),
      Wallet(cards: [flat()]),
      now,
    ).single;
    expect(ch.impactPaisePerYear, -rupees(1095));
  });
}
