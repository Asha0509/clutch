import 'dart:convert';
import 'dart:io';

import 'package:clutch/data/backup.dart';
import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/error_log.dart';
import 'package:clutch/data/platform/widget_data.dart';
import 'package:clutch/data/platform/entry.dart';
import 'package:clutch/data/platform/notifications.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Same fictional catalogue as the engine's golden tests.
final _fixture = File(
  '../packages/clutch_engine/test/fixtures/catalogue_example.json',
).readAsStringSync();

/// Friday 11 Dec 2026, 19:40.
final _now = DateTime(2026, 12, 11, 19, 40);

const _cashback = UserCard(
  id: 'cb',
  catalogueCardId: 'testbank-cashback',
  bank: 'Testbank',
  name: 'Cashback',
  last4: '1111',
  network: CardNetwork.visa,
  billingDay: 10,
  dueDay: 30,
  anniversaryMonth: 3,
);
const _flat = UserCard(
  id: 'fl',
  catalogueCardId: 'otherbank-flat',
  bank: 'Otherbank',
  name: 'Flat',
  last4: '3333',
  network: CardNetwork.visa,
  billingDay: 3,
  dueDay: 23,
  anniversaryMonth: 8,
  isDefault: true,
);
const _croma = Merchant(
  name: 'Croma',
  category: SpendCategory.electronics,
  mcc: '5732',
  confidence: 0.95,
);

class _Phone extends AppEntry {
  int up = 0;

  @override
  Future<int?> uptime() async => up;
}

void main() {
  late ClutchDb db;
  late RealClutchRepository repo;

  setUp(() async {
    db = ClutchDb(NativeDatabase.memory());
    repo = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
    );
    await repo.saveCard(_cashback);
    await repo.saveCard(_flat);
  });
  tearDown(() => db.close());

  Purchase croma(int rupeesAmount) => Purchase(
    amountPaise: rupees(rupeesAmount),
    merchant: _croma,
    channel: PayChannel.cardTap,
    at: _now,
  );

  test('cards round-trip; one default at a time', () async {
    await repo.saveCard(
      const UserCard(
        id: 'cb',
        catalogueCardId: 'testbank-cashback',
        bank: 'Testbank',
        name: 'Cashback',
        last4: '1111',
        network: CardNetwork.visa,
        billingDay: 10,
        dueDay: 30,
        anniversaryMonth: 3,
        isDefault: true,
      ),
    );
    final cards = await repo.watchCards().first;
    expect(cards.map((c) => c.id), unorderedEquals(['cb', 'fl']));
    expect(cards.where((c) => c.isDefault).single.id, 'cb');
  });

  test('recommend matches the engine golden and logs the suggestion', () async {
    final r = await repo.recommend(croma(20000));
    expect(r.best.methodId, 'cb');
    expect(r.best.valuePaise, 136666);
    expect(r.best.savedVsDefaultPaise, 106666);
    final logged = await db.select(db.suggestions).getSingle();
    expect(logged.defaultValuePaise, rupees(300));
  });

  test('confirming a payment moves savings, insights and offer use', () async {
    await repo.confirmPayment(croma(20000), methodId: 'cb');

    final dash = await repo.watchDashboard().first;
    expect(dash.savedThisMonthPaise, 106666); // ₹1,366.66 − ₹300
    expect(dash.savedTodayPaise, 106666);

    final ins = await repo.watchInsights(Period.month).first;
    expect(ins.spendPaise, rupees(20000));
    expect(ins.rewardsPaise, rupees(200)); // 1% on Cashback
    expect(ins.missedPaise, 0);
    expect(ins.byCard, {'Testbank Cashback': rupees(20000)});

    // Once per card per month: a second Croma payment gets no offer.
    final again = await repo.recommend(croma(20000));
    expect(again.best.offerLabel, isNull);
  });

  test('not following the suggestion counts as missed savings', () async {
    await repo.confirmPayment(croma(20000), methodId: 'fl');
    final ins = await repo.watchInsights(Period.month).first;
    expect(ins.savedPaise, 0);
    expect(ins.missedPaise, 136666 - rupees(300));
  });

  test('a category picked once is remembered for that payee', () async {
    const raw = 'upi://pay?pa=corner@ybl&pn=Corner%20Shop';
    final before = await repo.resolveScan(raw);
    expect(before.category, SpendCategory.other);
    await repo.setMerchantCategory(before, SpendCategory.grocery);
    final after = await repo.resolveScan(raw);
    expect(after.category, SpendCategory.grocery);
    expect(after.confidence, 1.0);
  });

  test('offers list eligible held cards; bank change is priced', () async {
    final offers = await repo.offers(query: 'cro');
    expect(offers.single.eligibleCardLabels, ['Testbank Cashback']);
    expect(offers.single.maxDiscountPaise, rupees(3500));

    final alerts = await repo.watchAlerts().first;
    final change = alerts.firstWhere((a) => a.kind == AlertKind.bankChange);
    expect(change.deepLink, '/bank-change/testbank-cashback-2027-01');
    final detail = await repo.bankChange('testbank-cashback-2027-01');
    expect(detail.cardLabel, 'Testbank Cashback');
    expect(detail.diffs.single.after, '3%');
  });

  test('a dismissed alert stops showing', () async {
    final before = await repo.watchAlerts().first;
    await repo.dismissAlert(before.first.id);
    final after = await repo.watchAlerts().first;
    expect(after.map((a) => a.id), isNot(contains(before.first.id)));
  });

  test('pay handoff needs a UPI ID', () async {
    expect(await repo.openPayApp(_croma, rupees(100)), isFalse);
  });

  test('new alerts are notified once', () async {
    final first = await repo.takeUnnotifiedAlerts();
    expect(first, isNotEmpty);
    expect(await repo.takeUnnotifiedAlerts(), isEmpty);
  });

  test(
    'unknown payee: categoriser fills the category when confident',
    () async {
      final model = MerchantCategoriser.fromJson(
        jsonDecode(
          File('../packages/clutch_engine/assets/categoriser.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      final withModel = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => _now,
        loadCategoriser: () async => model,
      );
      final m = await withModel.resolveScan(
        'upi://pay?pa=q9@ybl&pn=Apollo%20Pharmacy&mc=1234',
      );
      expect(m.category, SpendCategory.pharmacy);
      expect(m.confidence, greaterThanOrEqualTo(0.7));
    },
  );

  test(
    'pilot stats count without amounts; delete everything clears them',
    () async {
      await repo.recommend(croma(20000));
      await repo.recommend(croma(500));
      await repo.confirmPayment(croma(20000), methodId: 'cb'); // followed
      final st = await repo.pilotStats();
      expect(st.checksLast7Days, 1); // same minute: one check
      expect(st.paymentsConfirmed, 1);
      expect(st.suggestionsFollowed, 1);
      expect(st.cards, 2);
      expect(st.daysActive, 1);
      expect(st.shareText, isNot(contains('Croma')));

      await repo.deleteAllData();
      expect(await repo.watchCards().first, isEmpty);
      expect((await repo.pilotStats()).suggestionsShown, 0);
    },
  );

  test('weekly reminder: only on Sunday, once', () async {
    expect(await repo.takeWeeklyReminder(), isFalse); // 11 Dec 2026 is a Friday
    var sunday = DateTime(2026, 12, 13, 0, 5);
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => sunday,
    );
    expect(await r.takeWeeklyReminder(), isTrue);
    expect(await r.takeWeeklyReminder(), isFalse);
    sunday = DateTime(2026, 12, 20, 0, 5);
    expect(await r.takeWeeklyReminder(), isTrue);
  });

  test('weekly note with no spends is the add-your-spends nudge', () async {
    final note = await RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => DateTime(2026, 12, 13, 0, 5),
    ).takeWeeklyNote();
    expect(note!.link, '/pay');
  });

  test('weekly note prices last week', () async {
    await repo.confirmPayment(croma(10000), methodId: 'flat');
    final note = await RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => DateTime(2026, 12, 13, 0, 5),
    ).takeWeeklyNote();
    expect(note!.link, '/insights');
    expect(note.title, startsWith('This week: ₹'));
    expect(note.body, startsWith('You missed ₹'));
  });

  test(
    'backup reminder: Saturdays, monthly, not after a recent backup',
    () async {
      var now = DateTime(2026, 12, 12, 0, 5); // Saturday
      final r = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => now,
      );
      expect(await r.takeBackupReminder(), isTrue);
      expect(await r.takeBackupReminder(), isFalse); // once this month
      now = DateTime(2027, 1, 2, 0, 5); // Saturday, new month
      await r.exportBackup('passphrase');
      expect(await r.takeBackupReminder(), isFalse); // just backed up
      now = DateTime(2027, 2, 6, 0, 5); // 35 days later
      expect(await r.takeBackupReminder(), isTrue);
    },
  );

  test('debug report: products and unlisted cards, no numbers', () async {
    await repo.saveCard(
      UserCard(
        id: 'other',
        catalogueCardId: '${RealClutchRepository.unlistedCardPrefix}rbl bank',
        bank: 'RBL Bank',
        name: 'Other card (rules not in Clutch yet)',
        last4: '9876',
        network: CardNetwork.visa,
        billingDay: 5,
        dueDay: 25,
        anniversaryMonth: 1,
      ),
    );
    await repo.confirmPayment(croma(4321), methodId: 'cb');
    final r = await repo.debugReport();
    expect(r, contains('RBL Bank Other card'));
    expect(r, contains('not in the catalogue'));
    expect(r, isNot(contains('9876')));
    expect(r, isNot(contains('4321')));
    expect(r, contains('Recent errors: none'));
  });

  test('"Was this right?" is in the report without amount or payee', () async {
    await repo.saveCard(_cashback);
    await repo.rateSuggestion(
      croma(4321),
      suggestedMethodId: 'cb',
      problem: SuggestionProblem.discountMissing,
    );
    await repo.rateSuggestion(
      Purchase(
        amountPaise: rupees(777),
        merchant: const Merchant(
          name: 'Private Person',
          category: SpendCategory.other,
          upiId: 'private@okaxis',
        ),
        channel: PayChannel.upiQr,
        at: _now,
      ),
      suggestedMethodId: 'ob:upi',
    );
    final r = await repo.debugReport();
    expect(r, contains('discountMissing · testbank-cashback · croma'));
    expect(r, contains('right · upi · other shop'));
    for (final secret in ['4321', '777', 'Private', 'private@', '1111']) {
      expect(r, isNot(contains(secret)));
    }
    for (var i = 0; i < 60; i++) {
      await repo.rateSuggestion(croma(100), suggestedMethodId: 'cb');
    }
    expect('· croma'.allMatches(await repo.debugReport()), hasLength(50));
    await repo.deleteAllData();
    expect(await repo.debugReport(), isNot(contains('rated')));
  });

  test('closest to a reward: only targets already started', () async {
    await repo.saveCard(_cashback);
    expect(await repo.closestRewards(), isEmpty);
    await repo.confirmPayment(croma(20000), methodId: 'cb');
    final left = [
      for (final m in await repo.closestRewards()) m.remainingPaise,
    ];
    // Fee waiver at ₹1,00,000, milestone at ₹1,50,000.
    expect(left, [rupees(80000), rupees(130000)]);
  });

  test('feed settings are saved, and hiding an item sticks', () async {
    final first = (await repo.watchBankFeed().first).latest;
    expect(first, isNotEmpty);
    await repo.setFeedPrefs(
      const FeedPrefs(
        banks: {'Testbank'},
        mutedCardIds: {'cb'},
        hiddenTopics: {FeedTopic.lounge},
        notifyFromPaise: 50000,
      ),
    );
    final p = await repo.feedPrefs();
    expect(p.banks, {'Testbank'});
    expect(p.mutedCardIds, {'cb'});
    expect(p.hiddenTopics, {FeedTopic.lounge});
    expect(p.notifyFromPaise, 50000);
    expect(await repo.feedBanks(), containsAll(['Otherbank', 'Testbank']));
    await repo.feedItemOpened(first.first);
    await repo.hideFeedItem(first.first.id);
    expect(
      (await repo.watchBankFeed().first).latest,
      hasLength(first.length - 1),
    );
    await repo.hideFeedItem(first.first.id, hidden: false);
    expect((await repo.watchBankFeed().first).latest, hasLength(first.length));
  });

  test('a bank change below the chosen ₹ effect is not notified', () async {
    bool bank(ClutchAlert a) => a.kind == AlertKind.bankChange;
    expect((await repo.watchAlerts().first).where(bank), isNotEmpty);
    await repo.setFeedPrefs(const FeedPrefs(notifyFromPaise: 1 << 40));
    expect((await repo.takeUnnotifiedAlerts()).where(bank), isEmpty);
    expect((await repo.watchAlerts().first).where(bank), isNotEmpty);
  });

  test('fixed + variable = total; tags, own choices and EMIs stick', () async {
    Transaction t(
      String id,
      String merchant,
      int rs,
      SpendCategory c, {
      TxnDirection direction = TxnDirection.spend,
    }) => Transaction(
      id: id,
      at: _now.subtract(const Duration(hours: 1)),
      amountPaise: rupees(rs),
      merchant: merchant,
      category: c,
      methodId: 'cb',
      direction: direction,
      source: TxnSource.manual,
    );
    await repo.addTransaction(t('a', 'Landlord', 10000, SpendCategory.rent));
    await repo.addTransaction(t('b', 'Gym', 2000, SpendCategory.other));
    await repo.addTransaction(t('c', 'Cafe', 500, SpendCategory.dining));
    await repo.addTransaction(
      t('d', 'Cafe', 100, SpendCategory.dining, direction: TxnDirection.refund),
    );
    Future<SpendsSummary> spends() => repo
        .watchSpends(
          _now.subtract(const Duration(days: 1)),
          _now.add(const Duration(days: 1)),
        )
        .first;

    // Total 10,000 + 2,000 + 500 − 100 = 12,400; fixed is the rent.
    var s = await spends();
    expect(s.totalPaise, rupees(12400));
    expect(s.fixedPaise, rupees(10000));
    expect(s.variablePaise, rupees(2400));
    expect(s.byMethodCategory.values.single[SpendCategory.dining], rupees(400));

    await repo.setFixedSpend('Gym', true);
    await repo.setTransactionTag('b', SpendTag.work);
    await repo.saveEmi(
      Emi(
        id: 'e',
        name: 'Phone',
        instalmentPaise: rupees(1000),
        instalments: 12,
        firstDueOn: _now.add(const Duration(days: 3)),
      ),
    );
    // Editing the payment afterwards keeps its tag.
    await repo.updateTransaction(t('b', 'Gym', 2000, SpendCategory.other));
    s = await spends();
    expect(s.fixedPaise, rupees(12000));
    expect(s.variablePaise, rupees(400));
    expect(s.byTag, {
      SpendTag.personal: rupees(10400),
      SpendTag.work: rupees(2000),
    });
    expect(s.emiMonthlyPaise, rupees(1000));
    expect(s.totalPaise, rupees(12400));

    expect(
      () => repo.saveEmi(
        Emi(
          id: 'x',
          name: 'Bad',
          instalmentPaise: 0,
          instalments: 1,
          firstDueOn: _now,
        ),
      ),
      throwsArgumentError,
    );
    await repo.removeEmi('e');
    expect(await repo.watchEmis().first, isEmpty);
  });

  test('new cards: says how much history is missing', () async {
    await repo.confirmPayment(croma(700), methodId: 'cb');
    final n = await repo.newCards();
    expect(n.enoughHistory, isFalse);
    expect(n.cards, isEmpty);
  });

  test('the widget shows no amount while the app has a PIN', () async {
    await repo.confirmPayment(croma(700), methodId: 'cb');
    Future<String> shown() async =>
        widgetData(await repo.widgetSnapshot(), _now).values.join(' ');
    final amount = RegExp(r'₹\s?\d');
    expect(await shown(), matches(amount));
    await repo.setPin('123456');
    expect(await shown(), isNot(matches(amount)));
    expect(await shown(), contains('₹•••'));
    await repo.setPin(null);
    expect(await shown(), matches(amount));
  });

  test(
    'lounge visits about to lapse: only for someone who uses them',
    () async {
      final late = DateTime(2026, 12, 24, 10);
      final r = RealClutchRepository(
        db,
        CatalogueStore(db, loadSeed: () async => _fixture),
        clock: () => late,
      );
      Future<List<ClutchAlert>> lapsing() async => [
        for (final a in await r.watchAlerts().first)
          if (a.kind == AlertKind.pointsExpiring) a,
      ];
      expect(await lapsing(), isEmpty);
      await r.logBenefitUse('cb:lounge');
      final a = (await lapsing()).single;
      expect(a.title, contains('1 left'));
      expect(a.body, contains('7 days')); // 31 December
      await r.dismissAlert(a.id);
      expect(await lapsing(), isEmpty);
    },
  );

  test(
    'renewal advice: too early on day one, null for an unknown card',
    () async {
      expect(
        (await repo.renewalAdvice('cb'))!.verdict,
        RenewalVerdict.tooEarly,
      );
      expect(await repo.renewalAdvice('nope'), isNull);
    },
  );

  test('"Still using it?" is remembered', () async {
    await repo.addSubscription(
      Subscription(
        id: 's',
        merchant: 'Netflix',
        amountPaise: rupees(649),
        cadence: Cadence.monthly,
        nextChargeOn: _now,
        methodId: 'cb',
      ),
    );
    Future<bool?> using() async =>
        (await repo.watchSubscriptions().first).single.stillUsing;
    expect(await using(), isNull);
    await repo.answerSubscription('s', stillUsing: false);
    expect(await using(), isFalse);
  });

  test('error log redaction', () {
    expect(
      ErrorLog.redact('paid 12500 to shop@okaxis card 4111'),
      'paid ### to <id> card ###',
    );
  });

  test('wrong PINs: 5 free, then a growing wait, reset on success', () async {
    var now = _now;
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => now,
    );
    await r.setPin('2468');
    for (var i = 0; i < 5; i++) {
      expect(await r.unlockWithPin('0000'), isFalse);
    }
    expect(await r.pinRetryIn(), const Duration(seconds: 30));
    expect(await r.unlockWithPin('2468'), isFalse); // locked: not even checked
    now = now.add(const Duration(seconds: 31));
    expect(await r.pinRetryIn(), isNull);
    expect(await r.unlockWithPin('1111'), isFalse); // 6th wrong
    expect(await r.pinRetryIn(), const Duration(seconds: 60));
    now = now.add(const Duration(seconds: 61));
    expect(await r.unlockWithPin('2468'), isTrue);
    expect(await r.pinRetryIn(), isNull);
    expect(await r.unlockWithPin('0000'), isFalse); // count starts over
    expect(await r.pinRetryIn(), isNull);
  });

  test('setup: not again for a bank account only, or once finished', () async {
    expect(await repo.needsSetup(), isFalse);
    await repo.removeCard('cb');
    await repo.removeCard('fl');
    expect(await repo.needsSetup(), isTrue);
    await repo.saveAccount(
      const BankAccount(id: 'a1', bank: 'Testbank', label: 'Savings'),
    );
    expect(await repo.needsSetup(), isFalse);
    await repo.removeAccount('a1');
    await repo.setupDone();
    expect(await repo.needsSetup(), isFalse);
  });

  test('the wait never runs out, however many wrong PINs', () async {
    await repo.setPin('2468');
    for (final fails in [12, 63, 64, 70, 500]) {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'pin_fails',
              value: '$fails,${_now.toIso8601String()}',
            ),
          );
      expect(await repo.pinRetryIn(), const Duration(hours: 1));
    }
  });

  test('moving the clock forward does not end the PIN wait', () async {
    final phone = _Phone()..up = 5000000;
    var now = _now;
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => now,
      entry: phone,
    );
    await r.setPin('2468');
    for (var i = 0; i < 5; i++) {
      expect(await r.unlockWithPin('1111'), isFalse);
    }
    now = now.add(const Duration(days: 1));
    expect(await r.pinRetryIn(), const Duration(seconds: 30));
    expect(await r.unlockWithPin('2468'), isFalse);
    phone.up = 10000; // restarted 10 s ago
    expect(await r.pinRetryIn(), const Duration(seconds: 20));
    phone.up = 31000;
    expect(await r.unlockWithPin('2468'), isTrue);
  });

  test('a backup made by 0.1.7 (fewer rounds) still opens', () async {
    final salt = List.filled(16, 7);
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    ).deriveKeyFromPassword(password: 'passphrase', nonce: salt);
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode('{"a":1}'),
      secretKey: key,
    );
    final text =
        'clutch-backup-1:${base64.encode([...salt, ...box.nonce, ...box.cipherText, ...box.mac.bytes])}';
    expect(await decryptBackup(text, 'passphrase'), '{"a":1}');
  });

  test('another app can only open the store search', () async {
    final c = Catalogue.fromJson(jsonDecode(_fixture) as Map<String, dynamic>);
    String? go(String r) => routeForLaunch({'route': r}, c);
    expect(go('/stores?q=Amazon&amount=500'), '/stores?q=Amazon&amount=500');
    expect(go('/settings'), isNull);
    expect(go('/cards/cb'), isNull);
    expect(go('/stores/../settings'), isNull);
  });

  test('typing an amount is one check, not one per digit', () async {
    var now = _now;
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => now,
    );
    for (final a in [1, 12, 120, 1200]) {
      await r.recommend(croma(a));
      now = now.add(const Duration(milliseconds: 400));
    }
    expect((await r.pilotStats()).suggestionsShown, 1);
    now = now.add(const Duration(minutes: 5));
    await r.recommend(croma(300));
    expect((await r.pilotStats()).suggestionsShown, 2);
  });

  test('card detail says when Clutch has no rules for the card', () async {
    expect((await repo.watchCardDetail('cb').first).rulesKnown, isTrue);
    await repo.saveCard(
      UserCard(
        id: 'other',
        catalogueCardId: '${RealClutchRepository.unlistedCardPrefix}rbl bank',
        bank: 'RBL Bank',
        name: 'Other card',
        last4: '1111',
        network: CardNetwork.visa,
        billingDay: 5,
        dueDay: 25,
        anniversaryMonth: 1,
      ),
    );
    expect((await repo.watchCardDetail('other').first).rulesKnown, isFalse);
  });

  test('app lock turns on only after a successful unlock', () async {
    var ok = false;
    final r = RealClutchRepository(
      db,
      CatalogueStore(db, loadSeed: () async => _fixture),
      clock: () => _now,
      unlockDevice: (_) async => ok,
    );
    expect(await r.setAppLock(true), isFalse);
    expect(await r.appLockEnabled(), isFalse);
    ok = true;
    expect(await r.setAppLock(true), isTrue);
    expect(await r.appLockEnabled(), isTrue);
    expect(await r.setAppLock(false), isFalse);
  });

  test(
    'encrypted backup round-trips; wrong passphrase changes nothing',
    () async {
      await repo.confirmPayment(croma(20000), methodId: 'cb');
      final backup = await repo.exportBackup('correct horse');
      expect(backup, startsWith('clutch-backup-1:'));
      expect(backup, isNot(contains('Croma'))); // encrypted

      await expectLater(
        repo.importBackup(backup, 'wrong'),
        throwsA(isA<FormatException>()),
      );
      expect(await repo.watchCards().first, hasLength(2)); // untouched

      await repo.deleteAllData();
      await repo.importBackup(backup, 'correct horse');
      expect(await repo.watchCards().first, hasLength(2));
      final ins = await repo.watchInsights(Period.month).first;
      expect(ins.spendPaise, rupees(20000));
    },
  );

  test('backup keeps statements, PIN, settings and SMS de-dup', () async {
    await repo.confirmPayment(croma(500), methodId: 'cb');
    await repo.setPin('2468');
    await db.into(db.smsSeen).insert(SmsSeenCompanion.insert(hash: 'h1'));
    await db
        .into(db.statements)
        .insert(
          StatementsCompanion.insert(
            cardId: 'cb',
            statementDate: DateTime(2026, 11, 5),
            dueDate: DateTime(2026, 11, 25),
            totalDuePaise: rupees(500),
            pointsBalance: const Value(1210),
          ),
        );
    final backup = await repo.exportBackup('passphrase');

    await repo.deleteAllData();
    await repo.importBackup(backup, 'passphrase');
    expect(await repo.watchCards().first, hasLength(2));
    expect(await repo.hasPin(), isTrue);
    expect(await db.select(db.smsSeen).get(), hasLength(1));
    final st = await db.select(db.statements).getSingle();
    expect(st.pointsBalance, 1210);
    expect(st.statementDate, DateTime(2026, 11, 5));
  });

  test('restoring a file never switches this phone\'s lock off', () async {
    final open = await repo.exportBackup('passphrase'); // no PIN in it
    await repo.setPin('2468');
    await repo.importBackup(open, 'passphrase');
    expect(await repo.unlockWithPin('2468'), isTrue);
  });

  test('the lock screen knows how many PIN digits to draw', () async {
    expect(await repo.pinLength(), isNull);
    await repo.setPin('2468');
    expect(await repo.pinLength(), 4);
    await repo.setPin('135790');
    expect(await repo.pinLength(), 6);
    await repo.setPin(null);
    expect(await repo.pinLength(), isNull);
  });

  test('removing a card forgets its statement password', () async {
    await db
        .into(db.settings)
        .insert(SettingsCompanion.insert(key: 'pdfpw:cb', value: 'secret'));
    await repo.removeCard('cb');
    expect(
      (await db.select(db.settings).get()).map((s) => s.key),
      isNot(contains('pdfpw:cb')),
    );
  });

  test('removing a card or account removes what was recorded for it', () async {
    Transaction t(String id, String method) => Transaction(
      id: id,
      at: DateTime(2026, 12, 1),
      amountPaise: 10000,
      merchant: 'Shop',
      category: SpendCategory.dining,
      methodId: method,
      direction: TxnDirection.spend,
      source: TxnSource.sms,
    );
    await repo.saveAccount(
      const BankAccount(id: 'acc', bank: 'Testbank', label: 'Savings'),
    );
    await repo.addTransaction(t('a', 'cb'));
    await repo.addTransaction(t('b', 'fl'));
    await repo.addTransaction(t('c', 'acc:upi'));
    await db
        .into(db.statements)
        .insert(
          StatementsCompanion.insert(
            cardId: 'cb',
            statementDate: DateTime(2026, 11, 10),
            dueDate: DateTime(2026, 11, 30),
            totalDuePaise: 10000,
          ),
        );
    await repo.removeCard('cb');
    await repo.removeAccount('acc');
    expect((await db.select(db.payments).get()).map((p) => p.id), ['b']);
    expect(await db.select(db.statements).get(), isEmpty);
  });

  test('a faked notification tap opens only the alert screens', () {
    for (final ok in [
      '/',
      '/cards/cb',
      '/cards/cb/renewal',
      '/bank-change/x-1',
      '/insights',
      '/spends',
      '/transactions',
      '/pay',
      '/settings',
    ]) {
      expect(notificationRoute(ok), ok);
    }
    for (final no in [
      '/settings?statement=shared',
      '/pay?amount=1',
      '//evil.example',
      'https://evil.example',
    ]) {
      expect(notificationRoute(no), '/');
    }
  });

  test('the error log hides grouped and small amounts', () {
    expect(ErrorLog.redact('due 1,24,999 at x'), 'due ### at x');
    expect(ErrorLog.redact('paid Rs. 45 to a@b'), 'paid ₹# to <id>');
  });

  group('spent so far', () {
    const year = MilestonePeriod.feeYear;
    Future<SpendPeriod> feeYearOf(String id) async =>
        (await repo.spendPeriods(id)).singleWhere((p) => p.period == year);

    test('makes the card that is ₹100 from its waiver win', () async {
      final shop = Purchase(
        amountPaise: rupees(500),
        merchant: const Merchant(
          name: 'Clothing shop',
          category: SpendCategory.other,
          mcc: '5651',
        ),
        channel: PayChannel.cardTap,
        at: _now,
      );
      final before = (await repo.recommend(shop)).best;
      await repo.setSpentSoFar('cb', year, rupees(99900));
      final after = (await repo.recommend(shop)).best;
      expect(before.valuePaise, lessThan(rupees(1000)));
      expect(after.methodId, 'cb');
      expect(after.valuePaise, greaterThanOrEqualTo(rupees(1000)));
    });

    test('replaces earlier payments; later ones add to it', () async {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: 'old',
              at: DateTime(2026, 11, 1),
              amountPaise: rupees(700),
              merchantName: 'Croma',
              category: SpendCategory.electronics.name,
              channel: PayChannel.cardTap.name,
              methodId: 'cb',
              usedValuePaise: 0,
              bestValuePaise: 0,
              defaultValuePaise: 0,
              rewardsPaise: 0,
            ),
          );
      expect((await feeYearOf('cb')).spentPaise, rupees(700));
      await repo.setSpentSoFar('cb', year, rupees(80000));
      expect((await feeYearOf('cb')).spentPaise, rupees(80000));
      await repo.confirmPayment(croma(500), methodId: 'cb');
      final p = await feeYearOf('cb');
      expect(p.spentPaise, rupees(80500));
      expect(p.enteredOn, _now);
      expect(p.startsOn, DateTime(2026, 3));
      expect(p.unlocks, ['₹1,000 annual fee waived']);
    });

    test('survives editing the card and a backup', () async {
      await repo.setSpentSoFar('cb', year, rupees(80000));
      await repo.saveCard(_cashback);
      expect((await feeYearOf('cb')).spentPaise, rupees(80000));
      final backup = await repo.exportBackup('passphrase');
      await repo.deleteAllData();
      expect(await db.select(db.spendStarts).get(), isEmpty);
      await repo.importBackup(backup, 'passphrase');
      expect((await feeYearOf('cb')).spentPaise, rupees(80000));
    });

    test('can be replaced, cleared, and goes with the card', () async {
      await repo.setSpentSoFar('cb', year, rupees(80000));
      await repo.setSpentSoFar('cb', year, rupees(70000));
      expect((await feeYearOf('cb')).spentPaise, rupees(70000));
      await repo.setSpentSoFar('cb', year, null);
      expect((await feeYearOf('cb')).enteredOn, isNull);
      await repo.setSpentSoFar('cb', year, rupees(1));
      await repo.removeCard('cb');
      expect(await db.select(db.spendStarts).get(), isEmpty);
    });

    test('upgrading a 0.1.7 database keeps its cards', () async {
      final dir = Directory.systemTemp.createTempSync('clutch_v9');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/db.sqlite');
      RealClutchRepository open(ClutchDb d) => RealClutchRepository(
        d,
        CatalogueStore(d, loadSeed: () async => _fixture),
        clock: () => _now,
      );
      // 0.1.7 = schema 9: everything but the new table.
      final old = ClutchDb(NativeDatabase(file));
      await open(old).saveCard(_cashback);
      await old.customStatement('DROP TABLE spend_starts');
      await old.customStatement('ALTER TABLE payments DROP COLUMN tag');
      await old.customStatement('ALTER TABLE payments DROP COLUMN needs_check');
      await old.customStatement('ALTER TABLE payments DROP COLUMN refund_of');
      await old.customStatement('DROP TABLE payment_questions');
      // Its saved card data was never checked for a signature.
      await old
          .into(old.catalogueCache)
          .insertOnConflictUpdate(
            CatalogueCacheCompanion.insert(
              json: _fixture.replaceFirst(
                '"generated_at": "20',
                '"generated_at": "30',
              ),
              version: 'planted',
              fetchedAt: DateTime(2026),
            ),
          );
      await old.customStatement('PRAGMA user_version = 9');
      await old.close();

      final upgraded = ClutchDb(NativeDatabase(file));
      addTearDown(upgraded.close);
      expect(await upgraded.select(upgraded.catalogueCache).get(), isEmpty);
      final r = open(upgraded);
      expect((await r.watchCards().first).single.id, 'cb');
      await r.setSpentSoFar('cb', year, rupees(5));
      expect(await upgraded.select(upgraded.spendStarts).get(), hasLength(1));
      await r.confirmPayment(croma(500), methodId: 'cb');
      final t =
          (await r.watchTransactions(const TransactionQuery()).first).single;
      expect(t.tag, SpendTag.personal);
    });

    test('nothing to ask without a target; bad input is rejected', () async {
      expect(await repo.spendPeriods('fl'), isEmpty);
      expect(() => repo.setSpentSoFar('cb', year, -1), throwsArgumentError);
      expect(() => repo.setSpentSoFar('nope', year, 1), throwsArgumentError);
    });
  });

  test('Pay hands over the scanned QR, only for its own payee', () async {
    const qr = 'upi://pay?pa=ravi@ybl&pn=Ravi&mc=5411&tr=B1&am=90.00&cu=INR';
    final m = await repo.resolveScan(qr);
    expect(repo.payUri(m, rupees(90)).toString(), qr);
    const other = Merchant(
      name: 'Other',
      category: SpendCategory.other,
      upiId: 'other@ybl',
    );
    expect(repo.payUri(other, rupees(90)).queryParameters['tr'], isNull);
    expect(await repo.openPayAppWithoutAmount(_croma), isFalse);
  });

  test('a 0.1.0 backup (version 1) still restores', () async {
    await repo.confirmPayment(croma(700), methodId: 'cb');
    final v1 = await encryptBackup(
      jsonEncode({
        'version': 1,
        'cards': [for (final r in await db.select(db.cards).get()) r.toJson()],
        'accounts': const [],
        'payments': [
          // 0.1.0 had no tags
          for (final r in await db.select(db.payments).get())
            r.toJson()..remove('tag'),
        ],
        'overrides': const [],
      }),
      'old-passphrase',
    );
    await repo.deleteAllData();
    await repo.importBackup(v1, 'old-passphrase');
    expect(await repo.watchCards().first, hasLength(2));
    final ins = await repo.watchInsights(Period.month).first;
    expect(ins.spendPaise, rupees(700));
  });

  test('catalogue info comes from the seed until a fetch', () async {
    final info = await repo.catalogueInfo();
    expect(info.version, '2026.12.01-1');
  });

  test('a card the catalogue lacks can be added as "Other card"', () async {
    final found = await repo.searchCatalogue('testbank');
    final other = found.singleWhere(
      (s) => s.id.startsWith(RealClutchRepository.unlistedCardPrefix),
    );
    expect(other.bank, 'Testbank');
    // A bank Clutch has no cards for at all.
    final rbl = await repo.searchCatalogue('RBL Bank');
    expect(rbl.single.bank, 'RBL Bank');

    await repo.saveCard(
      UserCard(
        id: 'other',
        catalogueCardId: other.id,
        bank: other.bank,
        name: other.name,
        last4: '9999',
        network: CardNetwork.visa,
        billingDay: 5,
        dueDay: 25,
        anniversaryMonth: 1,
      ),
    );
    final r = await repo.recommend(croma(1000));
    expect(r.best.methodId, isNot('other')); // earns nothing known
    final detail = await repo.watchCardDetail('other').first;
    expect(detail.card.id, 'other');
  });

  test('theme choice is saved; light until set', () async {
    expect(await repo.themeMode(), AppThemeMode.light);
    await repo.setThemeMode(AppThemeMode.dark);
    expect(await repo.themeMode(), AppThemeMode.dark);
  });

  test('writeCheckoutHints does not inflate pilot stats', () async {
    await repo.writeCheckoutHints();
    final stats = await repo.pilotStats();
    expect(stats.suggestionsShown, 0);
    expect(stats.checksLast7Days, 0);
  });

  test(
    'saveCard rejects invalid last4 and same-bank duplicate last4',
    () async {
      await expectLater(
        repo.saveCard(
          const UserCard(
            id: 'bad',
            catalogueCardId: 'testbank-cashback',
            bank: 'Testbank',
            name: 'Cashback',
            last4: '12',
            network: CardNetwork.visa,
            billingDay: 10,
            dueDay: 30,
            anniversaryMonth: 3,
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repo.saveCard(
          const UserCard(
            id: 'dup-id',
            catalogueCardId: 'testbank-cashback',
            bank: 'Testbank',
            name: 'Cashback',
            last4: '1111',
            network: CardNetwork.visa,
            billingDay: 10,
            dueDay: 30,
            anniversaryMonth: 3,
          ),
        ),
        throwsStateError,
      );
    },
  );

  test('offers query matches by bank name as well as store', () async {
    final byBank = await repo.offers(query: 'testbank');
    expect(byBank, isNotEmpty);
  });

  test('excluded payments and refunds do not inflate insights spend', () async {
    await repo.addTransaction(
      Transaction(
        id: 's1',
        at: _now,
        amountPaise: rupees(5000),
        merchant: 'Amazon',
        category: SpendCategory.electronics,
        methodId: 'cb',
      ),
    );
    await repo.addTransaction(
      Transaction(
        id: 'r1',
        at: _now,
        amountPaise: rupees(2000),
        merchant: 'Amazon',
        category: SpendCategory.electronics,
        methodId: 'cb',
        direction: TxnDirection.refund,
      ),
    );
    await repo.addTransaction(
      Transaction(
        id: 'x1',
        at: _now,
        amountPaise: rupees(9000),
        merchant: 'Personal',
        category: SpendCategory.other,
        methodId: 'cb',
        excluded: true,
      ),
    );
    final ins = await repo.watchInsights(Period.month).first;
    expect(ins.spendPaise, rupees(3000));
  });

  test('points accuracy: predicted vs statement balance change', () async {
    const rp = UserCard(
      id: 'rp',
      catalogueCardId: 'testbank-rupay-points',
      bank: 'Testbank',
      name: 'RuPay Points',
      last4: '2222',
      network: CardNetwork.rupay,
      billingDay: 18,
      dueDay: 8,
      anniversaryMonth: 1,
    );
    await repo.saveCard(rp);
    await repo.confirmPayment(
      Purchase(
        amountPaise: rupees(1500),
        merchant: const Merchant(
          name: 'Swiggy',
          category: SpendCategory.dining,
          mcc: '5812',
        ),
        channel: PayChannel.cardTap,
        at: DateTime(2026, 11, 1),
      ),
      methodId: 'rp',
    );
    for (final (d, pts) in [
      (DateTime(2026, 10, 18), 1000),
      (DateTime(2026, 11, 18), 1100),
    ]) {
      await db
          .into(db.statements)
          .insert(
            StatementsCompanion.insert(
              cardId: 'rp',
              statementDate: d,
              dueDate: d.add(const Duration(days: 20)),
              totalDuePaise: rupees(1500),
              pointsBalance: Value(pts),
            ),
          );
    }
    final all = await repo.pointsAccuracy();
    expect(all.map((a) => a.cardId), ['rp']); // cashback cards have none
    expect(all.single.predictedPoints, 100);
    expect(all.single.statementPoints, 100);
    expect(all.single.errorBp, 0);
    final detail = await repo.watchCardDetail('rp').first;
    expect(detail.accuracy?.cycles, hasLength(1));
    expect(
      await repo.debugReport(),
      contains('Accuracy: Testbank RuPay Points'),
    );
  });

  test('short backup passphrase is rejected', () async {
    await expectLater(repo.exportBackup(''), throwsArgumentError);
    await expectLater(repo.exportBackup('1234567'), throwsArgumentError);
  });
}
