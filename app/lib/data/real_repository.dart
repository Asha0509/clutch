import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:clutch_engine/clutch_engine.dart'
    as engine
    show closestRewards, recommend;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show appFlavor;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'catalogue_store.dart';
import 'backup.dart';
import 'db.dart';
import 'real_ledger.dart';
import 'platform/app_lock.dart';
import 'platform/entry.dart';
import 'platform/error_log.dart';
import 'usage.dart';
import 'platform/gmail.dart';
import 'platform/sms.dart';
import 'platform/upi_handoff.dart';

/// The shipped repository: drift for state, the engine for every rupee.
class RealClutchRepository with RealLedger implements ClutchRepository {
  RealClutchRepository(
    this.db,
    this.catalogue, {
    DateTime Function()? clock,
    this.loadCategoriser,
    Future<bool> Function(String reason)? unlockDevice,
    this.isDemo = false,
    this.sms = const SmsSource(),
    this.gmail = const GmailSource(),
    this.onPaymentStarted,
    this.onDataDeleted,
    this.entry = const AppEntry(),
    this.usageServer = clutchServer,
    this.usageQueue = _usageFile,
  }) : _clock = clock ?? DateTime.now,
       _unlockDevice = unlockDevice ?? deviceUnlock;

  final Future<bool> Function(String reason) _unlockDevice;

  final String usageServer;
  final Future<File> Function() usageQueue;

  static Future<File> _usageFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/usage.jsonl');

  @override
  final bool isDemo;

  @override
  final SmsSource sms;
  @override
  final GmailSource gmail;

  @override
  final AppEntry entry;

  /// A statement PDF shared to Clutch, used by the next import instead of
  /// the picker.
  @override
  String? sharedStatementPath;

  /// Schedules the background "Did you pay?" check (WorkManager in the app).
  final void Function()? onPaymentStarted;

  /// Clears what Android still shows: notifications and the widget.
  final Future<void> Function()? onDataDeleted;

  @override
  Future<String> startPayment(
    Purchase purchase, {
    required String suggestedMethodId,
  }) async {
    final id = await super.startPayment(
      purchase,
      suggestedMethodId: suggestedMethodId,
    );
    onPaymentStarted?.call();
    return id;
  }

  @override
  final ClutchDb db;
  @override
  final CatalogueStore catalogue;
  final DateTime Function() _clock;

  @override
  DateTime clockNow() => _clock();
  static final _rng = Random.secure();

  /// Loads the merchant categoriser once, on the first scan. Null = none.
  final Future<MerchantCategoriser?> Function()? loadCategoriser;
  Future<MerchantCategoriser?>? _categoriser;

  /// Categories shown on Home and the widget.
  static const pickCategories = [
    SpendCategory.grocery,
    SpendCategory.dining,
    SpendCategory.fuel,
    SpendCategory.electronics,
    SpendCategory.travel,
  ];

  // --- state assembly ---

  @override
  Future<Wallet> wallet() async {
    final cards = await db.select(db.cards).get();
    final accounts = await db.select(db.accounts).get();
    return Wallet(
      cards: cards.map(_card).toList(),
      accounts: accounts.map(_account).toList(),
    );
  }

  @override
  Future<TrackerState> tracker({String? methodId, DateTime? near}) async {
    final rows =
        await (db.select(db.payments)
              ..where(
                (p) =>
                    p.excluded.equals(false) &
                    (methodId == null
                        ? const Constant(true)
                        : p.methodId.equals(methodId)) &
                    (near == null
                        ? const Constant(true)
                        : p.at.isBetweenValues(
                            near.subtract(const Duration(days: 400)),
                            near.add(const Duration(days: 1)),
                          )),
              )
              ..orderBy([(p) => OrderingTerm.asc(p.at)]))
            .get();
    final starts = await db.select(db.spendStarts).get();
    return TrackerState(
      payments: rows.map(_payment).toList(),
      spentSoFar: [
        for (final r in starts)
          if (MilestonePeriod.values.asNameMap()[r.period] case final period?)
            SpentSoFar(
              cardId: r.cardId,
              period: period,
              periodStart: r.periodStart,
              amountPaise: r.amountPaise,
              asOf: r.asOf,
            ),
      ],
    );
  }

  /// Re-runs [compute] whenever any table changes.
  Stream<T> _watch<T>(Future<T> Function() compute) async* {
    yield await compute();
    await for (final _ in db.tableUpdates()) {
      yield await compute();
    }
  }

  // --- Home and widget ---

  @override
  Stream<DashboardSummary> watchDashboard() => _watch(() async {
    final now = _clock();
    final rows = await (db.select(
      db.payments,
    )..where((p) => p.excluded.equals(false))).get();
    int savedSince(DateTime from) => rows
        .where((p) => p.direction == 'spend' && !p.at.isBefore(from))
        .fold(0, (a, p) => a + _saved(p));
    final alerts = await _alerts(now);
    return DashboardSummary(
      savedThisMonthPaise: savedSince(DateTime(now.year, now.month)),
      savedThisYearPaise: savedSince(DateTime(now.year)),
      savedTodayPaise: savedSince(DateTime(now.year, now.month, now.day)),
      nextMilestone: await _nextMilestone(now),
      todaysBest: await _picks(now),
      topAlerts: alerts.take(2).toList(),
    );
  });

  @override
  Future<WidgetSnapshot> widgetSnapshot() async {
    final now = _clock();
    final w = await wallet();
    final s = await tracker();
    // Next bill due: the soonest due date from today, and what Clutch
    // tracked in the cycle it bills.
    ({UserCard card, DateTime due, DateRange cycle})? next;
    final today = dateOnly(now);
    for (final card in w.cards) {
      final current = statementCycle(today, card.billingDay);
      final closed = statementCycle(
        current.start.subtract(const Duration(days: 1)),
        card.billingDay,
      );
      final lastDue = dueDateFor(closed.lastDay, card);
      final pick = lastDue.isBefore(today)
          ? (card: card, due: dueDateFor(today, card), cycle: current)
          : (card: card, due: lastDue, cycle: closed);
      if (next == null || pick.due.isBefore(next.due)) next = pick;
    }
    final duePaise = next == null
        ? null
        : spendIn(s, next.card.id, next.cycle, next.cycle.end);
    final dash = await watchDashboard().first;
    final alerts = await _alerts(now);
    return WidgetSnapshot(
      picks: dash.todaysBest,
      savedThisMonthPaise: dash.savedThisMonthPaise,
      nextMilestone: dash.nextMilestone,
      nextDueLabel: next?.card.label,
      nextDuePaise: duePaise,
      topAlertTitle: alerts.firstOrNull?.title,
      hideAmounts: await appLockEnabled() || await hasPin(),
      updatedAt: now,
    );
  }

  // --- Pay moment ---

  @override
  Future<Merchant> resolveScan(String rawQr) async {
    final m = await resolveName(rawQr);
    _lastScan = m.upiId == null ? null : (upiId: m.upiId!, raw: rawQr);
    return m;
  }

  /// [resolveScan] without touching the QR waiting to be paid: a bank SMS can
  /// arrive between the scan and Pay.
  @override
  Future<Merchant> resolveName(String rawQr) async {
    final model = await (_categoriser ??=
        loadCategoriser?.call() ?? Future.value());
    final m = resolveMerchant(
      rawQr,
      await catalogue.current(),
      categoriser: model?.call,
    );
    return _withOverride(m);
  }

  @override
  Future<List<Merchant>> searchStores(String query) async {
    final c = await catalogue.current();
    return [
      for (final e in searchMerchants(c, query))
        Merchant(
          name: e.names.first,
          category: e.category,
          mcc: e.mcc,
          confidence: 0.95,
        ),
    ];
  }

  @override
  Future<Recommendation> recommend(Purchase purchase) async {
    final now = _clock();
    final r = engine.recommend(
      purchase,
      await wallet(),
      await tracker(),
      await catalogue.current(),
      now,
    );
    // The pay screen asks again on every digit; one check at the counter is
    // one row. Within 60 s of the last, replace it with the latest answer.
    final last =
        await (db.select(db.suggestions)
              ..orderBy([(x) => OrderingTerm.desc(x.at)])
              ..limit(1))
            .getSingleOrNull();
    final row = SuggestionsCompanion.insert(
      at: now,
      bestMethodId: r.best.methodId,
      bestValuePaise: r.best.valuePaise,
      defaultValuePaise: r.best.valuePaise - r.best.savedVsDefaultPaise,
    );
    if (last != null && now.difference(last.at) < const Duration(seconds: 60)) {
      await (db.update(
        db.suggestions,
      )..where((x) => x.id.equals(last.id))).write(row);
    } else {
      await db.into(db.suggestions).insert(row);
    }
    return r;
  }

  @override
  Future<void> confirmPayment(Purchase purchase, {required String methodId}) =>
      recordClutchPayment(purchase, methodId: methodId);

  /// Records a Clutch payment with what was suggested; returns its id.
  @override
  Future<String> recordClutchPayment(
    Purchase purchase, {
    required String methodId,
  }) async {
    final now = _clock();
    final w = await wallet();
    final s = await tracker();
    final c = await catalogue.current();
    final r = engine.recommend(purchase, w, s, c, purchase.at);
    final options = [r.best, ...r.others];
    final used = options.where((o) => o.methodId == methodId).firstOrNull;
    final defaultValue = r.best.valuePaise - r.best.savedVsDefaultPaise;

    // Terms of the method actually used: rewards and the offer it got.
    final card = w.card(methodId);
    final method = card != null
        ? Method.card(card, c.card(card.catalogueCardId, at: purchase.at))
        : _accountMethod(w, methodId);
    final t = method == null
        ? null
        : score(method, purchase, w, s, c, purchase.at);

    final defaultCard = w.defaultCard;
    final extra = card != null && card.paysInFull && defaultCard != null
        ? daysToPay(purchase.at, card) - daysToPay(purchase.at, defaultCard)
        : 0;

    final m = purchase.merchant;
    // Time + random suffix: unique even for two confirms in the same instant.
    final id =
        '${now.microsecondsSinceEpoch}-${_rng.nextInt(1 << 32).toRadixString(16)}';
    await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            id: id,
            at: purchase.at,
            amountPaise: purchase.amountPaise,
            merchantName: m.name,
            upiId: Value(m.upiId),
            mcc: Value(m.mcc),
            category: m.category.name,
            confidence: Value(m.confidence),
            isPerson: Value(m.isPerson),
            channel: purchase.channel.name,
            isInternational: Value(purchase.isInternational),
            methodId: methodId,
            offerId: Value(t?.offer?.id),
            usedValuePaise: used?.valuePaise ?? 0,
            bestValuePaise: r.best.valuePaise,
            defaultValuePaise: defaultValue,
            rewardsPaise: t?.rewards ?? 0,
            extraDays: Value(extra > 0 ? extra : 0),
          ),
        );
    await _pointsFor(card, c, s, id, purchase, methodId, t?.offer?.id);
    return id;
  }

  Future<void> _pointsFor(
    UserCard? card,
    Catalogue c,
    TrackerState s,
    String id,
    Purchase purchase,
    String methodId,
    String? offerId,
  ) async {
    if (card != null) {
      final rules = c.card(card.catalogueCardId, at: purchase.at);
      final pay = ConfirmedPayment(
        id: id,
        purchase: purchase,
        methodId: methodId,
        offerId: offerId,
      );
      if (rules != null && card.pointsBalance != null) {
        final pts = pointsEarned(pay, card, rules, s, c);
        if (pts > 0) {
          await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
            CardsCompanion(pointsBalance: Value(card.pointsBalance! + pts)),
          );
        }
      }
    }
  }

  @override
  Future<void> setMerchantCategory(Merchant merchant, SpendCategory category) =>
      db
          .into(db.merchantOverrides)
          .insertOnConflictUpdate(
            MerchantOverridesCompanion.insert(
              payeeKey: _payeeKey(merchant),
              category: category.name,
            ),
          );

  @override
  Future<String?> pickImage() => entry.pickImage();

  /// Store websites. Android hands these links to the store's app when it's
  /// installed (verified app links), else they open in the browser.
  static const storeLinks = {
    'amazon': 'https://www.amazon.in/',
    'flipkart': 'https://www.flipkart.com/',
    'swiggy': 'https://www.swiggy.com/',
    'zomato': 'https://www.zomato.com/',
    'myntra': 'https://www.myntra.com/',
    'ajio': 'https://www.ajio.com/',
    'nykaa': 'https://www.nykaa.com/',
    'bigbasket': 'https://www.bigbasket.com/',
    'blinkit': 'https://blinkit.com/',
    'zepto': 'https://www.zeptonow.com/',
    'makemytrip': 'https://www.makemytrip.com/',
    'bookmyshow': 'https://in.bookmyshow.com/',
  };

  /// The link for a store name ("Amazon", "amazon.in", "Swiggy Instamart").
  static String? storeLink(String name) {
    final n = name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    for (final e in storeLinks.entries) {
      if (n.startsWith(e.key)) return e.value;
    }
    return null;
  }

  @override
  Future<bool> openStore(String storeName) async {
    final link = storeLink(storeName);
    if (link == null) return false;
    try {
      return await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      return false;
    }
  }

  /// Tries with the amount first; some UPI apps reject an unsigned merchant
  /// intent that carries one, so retry with the payee only.
  @override
  Future<bool> openPayApp(Merchant merchant, int amountPaise) async =>
      merchant.upiId != null &&
      (await openUpi(payUri(merchant, amountPaise)) ||
          await openUpi(payUri(merchant, null)));

  @override
  Future<bool> openPayAppWithoutAmount(Merchant merchant) async =>
      merchant.upiId != null && await openUpi(payUri(merchant, null));

  /// The last QR scanned, to hand over as printed.
  // ponytail: in memory, so a retry after Android kills Clutch uses a rebuilt
  // link. Store it with the pending payment if testers hit that.
  ({String upiId, String raw})? _lastScan;

  @visibleForTesting
  Uri payUri(Merchant m, int? amountPaise) => upiPayUri(
    m,
    amountPaise: amountPaise,
    scannedQr: _lastScan?.upiId == m.upiId ? _lastScan?.raw : null,
  );

  // --- Cards and accounts ---

  @override
  Stream<List<UserCard>> watchCards() =>
      db.select(db.cards).watch().map((rows) => rows.map(_card).toList());

  @override
  Future<List<CatalogueCardSummary>> searchCatalogue(String query) async {
    final q = query.toLowerCase().trim();
    final c = await catalogue.current();
    final found = [
      for (final card in c.currentCards())
        if (!card.isDebit &&
            (q.isEmpty || card.label.toLowerCase().contains(q)))
          card.summary,
    ];
    // A card the catalogue doesn't have yet can still be added: Clutch tracks
    // its SMS, spends, dues and statements, and suggests it once its rules
    // are published (the catalogue updates on its own).
    final banks = {
      for (final card in c.currentCards())
        if (!card.isDebit) bankKey(card.bank): card.bank,
    };
    final matching = [
      for (final b in banks.values)
        if (q.isEmpty || b.toLowerCase().contains(q) || q.contains(bankKey(b)))
          b,
    ];
    if (matching.isEmpty && q.length >= 3) {
      matching.add(query.trim()); // a bank Clutch has no cards for yet
    }
    return [
      ...found,
      for (final b in matching)
        CatalogueCardSummary(
          id: '$unlistedCardPrefix${bankKey(b)}',
          bank: b,
          name: 'Other card (rules not in Clutch yet)',
          networks: const [],
        ),
    ];
  }

  /// catalogueCardId of a card the catalogue doesn't list ("Other card").
  static const unlistedCardPrefix = 'unlisted:';

  @override
  Future<List<CatalogueCardSummary>> debitCardsFor(String bank) async {
    final c = await catalogue.current();
    return [
      for (final card in c.currentCards())
        if (card.isDebit && bankKey(card.bank) == bankKey(bank)) card.summary,
    ];
  }

  @override
  Future<List<CardCondition>> cardConditions(String catalogueCardId) async =>
      (await catalogue.current()).card(catalogueCardId)?.conditions ?? const [];

  @override
  Future<void> saveCard(UserCard card) async {
    if (!RegExp(r'^\d{4}$').hasMatch(card.last4)) {
      throw ArgumentError('Card last 4 must be 4 digits');
    }
    await db.transaction(() async {
      final existing = await db.select(db.cards).get();
      final duplicate = existing.any(
        (c) =>
            c.id != card.id &&
            bankKey(c.bank) == bankKey(card.bank) &&
            c.last4 == card.last4,
      );
      if (duplicate) {
        throw StateError(
          'A ${card.bank} card ending in ${card.last4} is already in your wallet.',
        );
      }
      if (card.isDefault) {
        await db
            .update(db.cards)
            .write(const CardsCompanion(isDefault: Value(false)));
      }
      await db
          .into(db.cards)
          .insertOnConflictUpdate(
            CardsCompanion.insert(
              id: card.id,
              catalogueCardId: card.catalogueCardId,
              bank: card.bank,
              name: card.name,
              last4: card.last4,
              network: card.network.name,
              billingDay: card.billingDay,
              dueDay: card.dueDay,
              anniversaryMonth: card.anniversaryMonth,
              isDefault: Value(card.isDefault),
              paysInFull: Value(card.paysInFull),
              upiLinked: Value(card.upiLinked),
              pointsBalance: Value(card.pointsBalance),
              conditionsOff: Value(
                (card.conditionsOff.toList()..sort()).join(','),
              ),
            ),
          );
    });
    await adoptDetected(); // its SMS transactions move to it
  }

  @override
  /// The card and everything recorded for it: payments, statements,
  /// autopays, "spent so far", its statement password, waiting Pay taps and
  /// benefit check-ins (unless another card has the same benefits).
  Future<void> removeCard(String cardId) => db.transaction(() async {
    final card = (await wallet()).card(cardId);
    await _removeMethods([cardId]);
    await (db.delete(
      db.spendStarts,
    )..where((r) => r.cardId.equals(cardId))).go();
    await (db.delete(
      db.statements,
    )..where((r) => r.cardId.equals(cardId))).go();
    await (db.delete(db.settings)..where(
          (s) => s.key.isIn(['pdfpw:$cardId', 'limit:$cardId', 'avl:$cardId']),
        ))
        .go();
    await (db.delete(db.cards)..where((c) => c.id.equals(cardId))).go();
    final product = card?.catalogueCardId;
    final w = await wallet();
    final shared = w.cards.any((c) => c.catalogueCardId == product);
    final rules = product == null
        ? null
        : (await catalogue.current()).card(product, at: _clock());
    if (!shared && rules != null) {
      final ids = [for (final b in rules.benefits) b.id];
      await (db.delete(
        db.benefitUses,
      )..where((u) => u.benefitId.isIn(ids))).go();
    }
  });

  /// Payments (and their splits), autopays and waiting Pay taps of methods.
  Future<void> _removeMethods(List<String> methodIds) async {
    final ids = [
      for (final r in await (db.select(
        db.payments,
      )..where((p) => p.methodId.isIn(methodIds))).get())
        r.id,
    ];
    await (db.delete(
      db.payments,
    )..where((p) => p.methodId.isIn(methodIds) | p.splitOf.isIn(ids))).go();
    await (db.delete(
      db.autopays,
    )..where((a) => a.methodId.isIn(methodIds))).go();
    await (db.delete(
      db.pendingPayments,
    )..where((x) => x.suggestedMethodId.isIn(methodIds))).go();
  }

  @override
  Future<List<SpendPeriod>> spendPeriods(String cardId) async {
    final card = (await wallet()).card(cardId);
    if (card == null) return const [];
    return spendPeriodsFor(
      card,
      await tracker(),
      await catalogue.current(),
      _clock(),
    );
  }

  @override
  Future<void> setSpentSoFar(
    String cardId,
    MilestonePeriod period,
    int? amountPaise,
  ) async {
    if (amountPaise != null && amountPaise < 0) {
      throw ArgumentError.value(amountPaise, 'amountPaise', 'negative');
    }
    final card = (await wallet()).card(cardId);
    if (card == null) {
      throw ArgumentError.value(cardId, 'cardId', 'no such card');
    }
    if (amountPaise == null) {
      await (db.delete(db.spendStarts)..where(
            (r) => r.cardId.equals(cardId) & r.period.equals(period.name),
          ))
          .go();
      return;
    }
    final now = _clock();
    await db
        .into(db.spendStarts)
        .insertOnConflictUpdate(
          SpendStartsCompanion.insert(
            cardId: cardId,
            period: period.name,
            periodStart: milestoneRange(period, now, card).start,
            amountPaise: amountPaise,
            asOf: now,
          ),
        );
  }

  @override
  Future<List<MilestoneStatus>> milestones(String cardId) async {
    final w = await wallet();
    final card = w.card(cardId);
    if (card == null) return const [];
    return milestoneStatuses(
      card,
      await tracker(),
      await catalogue.current(),
      _clock(),
    );
  }

  @override
  Future<List<MilestoneStatus>> closestRewards() async => [
    for (final m in engine.closestRewards(
      (await wallet()).cards,
      await tracker(),
      await catalogue.current(),
      _clock(),
    ))
      if (m.progress > 0) m,
  ];

  @override
  Future<List<CapStatus>> caps(String cardId) async {
    final w = await wallet();
    final card = w.card(cardId);
    if (card == null) return const [];
    return capStatuses(
      card,
      await tracker(),
      await catalogue.current(),
      _clock(),
    );
  }

  @override
  Stream<List<BankAccount>> watchAccounts() =>
      db.select(db.accounts).watch().map((rows) => rows.map(_account).toList());

  @override
  Future<void> saveAccount(BankAccount account) async {
    await db.transaction(() async {
      if (account.isDefault) {
        await db
            .update(db.accounts)
            .write(const AccountsCompanion(isDefault: Value(false)));
      }
      await db
          .into(db.accounts)
          .insertOnConflictUpdate(
            AccountsCompanion.insert(
              id: account.id,
              bank: account.bank,
              label: account.label,
              hasDebitCard: Value(account.hasDebitCard),
              upiEnabled: Value(account.upiEnabled),
              isDefault: Value(account.isDefault),
              accountLast4: Value(account.accountLast4),
              debitLast4: Value(account.debitLast4),
              debitNetwork: Value(account.debitNetwork?.name),
              debitCatalogueId: Value(account.debitCatalogueId),
            ),
          );
    });
    await adoptDetected(); // its SMS transactions move to it
  }

  @override
  /// The account and its UPI, debit-card and net-banking payments.
  Future<void> removeAccount(String accountId) => db.transaction(() async {
    await _removeMethods([
      for (final k in ['upi', 'debit', 'netbanking']) '$accountId:$k',
      accountId,
    ]);
    await (db.delete(db.accounts)..where((a) => a.id.equals(accountId))).go();
  });

  // --- Alerts and changes ---

  @override
  Stream<List<ClutchAlert>> watchAlerts() => _watch(() => _alerts(_clock()));

  /// Due alerts not dismissed, plus priced changes from the last catalogue update.
  Future<List<ClutchAlert>> _alerts(DateTime now) async {
    final dismissed = (await (db.select(
      db.seenAlerts,
    )..where((a) => a.dismissed.equals(true))).get()).map((a) => a.id).toSet();
    final alerts = dueAlerts(
      await tracker(),
      await wallet(),
      await catalogue.current(),
      now,
    );
    final changes = {for (final ch in await changesAt(now)) ch.id: ch};
    return [
      for (final a in await limitAlerts(now))
        if (!dismissed.contains(a.id)) a,
      for (final a in alerts)
        if (!dismissed.contains(a.id))
          a.kind == AlertKind.bankChange &&
                  changes[a.id.replaceFirst('change-', '')] != null
              ? _withImpact(a, changes[a.id.replaceFirst('change-', '')]!)
              : a,
      for (final ch in changes.values)
        if (!alerts.any((a) => a.id == 'change-${ch.id}') &&
            !dismissed.contains('change-${ch.id}'))
          ClutchAlert(
            id: 'change-${ch.id}',
            kind: AlertKind.bankChange,
            title: '${ch.cardLabel} rules changed',
            body: ch.headline,
            actionLabel: 'See what it costs you',
            deepLink: '/bank-change/${ch.id}',
            createdAt: now,
            impactPaisePerYear: ch.impactPaisePerYear,
          ),
      // News about a card they hold that has no ₹ effect ("a benefit ends").
      for (final u in (await feedAt(now)).forYou)
        if (u.change == null &&
            u.relevance == FeedRelevance.yourCard &&
            daysBetween(u.publishedOn, now) <= 30 &&
            !dismissed.contains('update-${u.id}'))
          ClutchAlert(
            id: 'update-${u.id}',
            kind: AlertKind.bankChange,
            title: u.title,
            body: u.summary,
            actionLabel: 'Read it',
            deepLink: '/insights',
            createdAt: now,
          ),
      for (final a in await benefitAlerts(now))
        if (!dismissed.contains(a.id)) a,
      for (final ap in await watchAutopays().first)
        if (ap.nextDebitOn != null &&
            daysBetween(dateOnly(now), ap.nextDebitOn!) == 1 &&
            !dismissed.contains(
              'autopay-${ap.id}-${ap.nextDebitOn!.toIso8601String().substring(0, 10)}',
            ))
          ClutchAlert(
            id: 'autopay-${ap.id}-${ap.nextDebitOn!.toIso8601String().substring(0, 10)}',
            kind: AlertKind.dueDate,
            topic: AlertTopic.autopayTomorrow,
            title: 'Autopay tomorrow: ${ap.payee}',
            body: ap.maxAmountPaise == null
                ? '${ap.payee} will be charged tomorrow.'
                : 'Up to ${formatRupees(ap.maxAmountPaise!)} for ${ap.payee} tomorrow.',
            actionLabel: 'See autopays',
            deepLink: '/spends',
            createdAt: now,
          ),
    ]..sort((a, b) => _rank(a).compareTo(_rank(b)));
  }

  static int _rank(ClutchAlert a) => switch (a.kind) {
    AlertKind.dueDate => 0,
    AlertKind.bankChange => 1,
    AlertKind.renewalFee => 2,
    AlertKind.pointsExpiring => 3,
    AlertKind.milestoneClose => 4,
    AlertKind.capNearlyUsed => 5,
  };

  ClutchAlert _withImpact(ClutchAlert a, BankChange ch) => ClutchAlert(
    id: a.id,
    kind: a.kind,
    title: a.title,
    body: a.body,
    actionLabel: a.actionLabel,
    deepLink: a.deepLink,
    createdAt: a.createdAt,
    impactPaisePerYear: ch.impactPaisePerYear,
  );

  /// Announced changes (priced against the current rules) plus rule changes
  /// between the previous and current catalogue.
  @override
  Future<List<BankChange>> changesAt(DateTime now) async {
    final c = await catalogue.current();
    final prev = await catalogue.previous();
    final w = await wallet();
    final s = await tracker();
    final withoutAnnounced = Catalogue(
      version: c.version,
      generatedAt: c.generatedAt,
      mccCategories: c.mccCategories,
      upiCreditBlockedMccs: c.upiCreditBlockedMccs,
      merchants: c.merchants,
      cards: c.cards,
      offers: c.offers,
    );
    return [
      ...priceChanges(withoutAnnounced, c, s, w, now),
      if (prev != null)
        ...priceChanges(
          prev,
          c,
          s,
          w,
          now,
        ).where((ch) => !c.changes.any((x) => x.id == ch.id)),
    ];
  }

  @override
  Future<BankChange> bankChange(String id) async {
    final all = await changesAt(_clock());
    return all.firstWhere(
      (ch) => ch.id == id,
      orElse: () => throw StateError('No bank change $id'),
    );
  }

  /// True once a week, on Sunday: time to ask "Any other card spends this
  /// week?" so caps and milestones don't drift when people pay without Clutch.
  Future<bool> takeWeeklyReminder() async {
    final now = _clock();
    if (now.weekday != DateTime.sunday) return false;
    return _takeOnce(
      'weekly-${dateOnly(now).toIso8601String().substring(0, 10)}',
    );
  }

  /// Sunday's note: last 7 days' rewards earned and missed. Falls back to
  /// the "add your card spends" nudge when nothing was spent.
  Future<({String title, String body, String link})?> takeWeeklyNote() async {
    if (!await takeWeeklyReminder()) return null;
    final now = _clock();
    final r = await watchMissedSavings(
      now.subtract(const Duration(days: 7)),
      now,
    ).first;
    if (r.transactionsChecked == 0) {
      return (
        title: 'Any other card spends this week?',
        body: 'Add them so your caps and milestones stay right.',
        link: '/pay',
      );
    }
    final missed = r.bestPaise - r.earnedPaise;
    final top = r.byBestMethod.entries.fold<MapEntry<String, int>?>(
      null,
      (a, e) => a == null || e.value > a.value ? e : a,
    );
    return (
      title: 'This week: ${formatRupees(r.earnedPaise)} earned on your cards',
      body: missed > 0 && top != null
          ? 'You missed ${formatRupees(missed)}. '
                'Most of it by not using ${top.key}.'
          : 'Every payment went on your best option.',
      link: '/insights',
    );
  }

  /// Once a month (on a Saturday, away from Sunday's note) while there is no
  /// backup from the last 30 days: the data lives only on this phone.
  Future<bool> takeBackupReminder() async {
    final now = _clock();
    if (now.weekday != DateTime.saturday) return false;
    if ((await watchCards().first).isEmpty) return false;
    final last = (await (db.select(
      db.settings,
    )..where((s) => s.key.equals(lastBackupKey))).getSingleOrNull())?.value;
    if (last != null &&
        now.difference(DateTime.parse(last)) < const Duration(days: 30)) {
      return false;
    }
    return _takeOnce('backup-${now.year}-${now.month}');
  }

  Future<bool> _takeOnce(String id) async {
    final seen = await (db.select(
      db.seenAlerts,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    if (seen != null) return false;
    await db.into(db.seenAlerts).insert(SeenAlertsCompanion.insert(id: id));
    return true;
  }

  /// Alerts not yet sent as notifications; marks them as sent.
  Future<List<ClutchAlert>> takeUnnotifiedAlerts() async {
    final seen = (await db.select(db.seenAlerts).get())
        .map((a) => a.id)
        .toSet();
    final fresh = [
      for (final a in await _alerts(_clock()))
        if (!seen.contains(a.id)) a,
    ];
    for (final a in fresh) {
      await db
          .into(db.seenAlerts)
          .insertOnConflictUpdate(SeenAlertsCompanion.insert(id: a.id));
    }
    // "Only tell me from ₹X a year": smaller ones stay in the app, unannounced.
    final least = (await feedPrefs()).notifyFromPaise;
    return [
      for (final a in fresh)
        if (a.kind != AlertKind.bankChange ||
            (a.impactPaisePerYear ?? 0).abs() >= least)
          a,
    ];
  }

  @override
  Future<void> dismissAlert(String id) => db
      .into(db.seenAlerts)
      .insertOnConflictUpdate(
        SeenAlertsCompanion.insert(id: id, dismissed: const Value(true)),
      );

  // --- Offers and insights ---

  @override
  Future<List<OfferSummary>> offers({String? query}) async {
    final c = await catalogue.current();
    final w = await wallet();
    final today = dateOnly(_clock());
    final q = query?.toLowerCase().trim() ?? '';
    final names = {for (final m in c.merchants) m.id: m.names.first};
    final out = <OfferSummary>[];
    for (final o in c.offers) {
      if (o.validTo.isBefore(today)) continue;
      final merchant = names[o.merchant] ?? o.merchant;
      if (q.isNotEmpty &&
          !merchant.toLowerCase().contains(q) &&
          !o.bank.toLowerCase().contains(q)) {
        continue;
      }
      out.add(
        OfferSummary(
          id: o.id,
          merchant: merchant,
          bank: o.bank,
          headline: o.title,
          validTo: o.validTo,
          eligibleCardLabels: [
            for (final card in w.cards)
              if (o.instrument == OfferInstrument.credit &&
                  bankKey(card.bank) == bankKey(o.bank) &&
                  (o.cardIds.isEmpty ||
                      o.cardIds.contains(card.catalogueCardId)) &&
                  !o.excludedCardIds.contains(card.catalogueCardId) &&
                  (o.networks.isEmpty || o.networks.contains(card.network)))
                card.label,
            for (final a in w.accounts)
              if (o.instrument != OfferInstrument.credit &&
                  bankKey(a.bank) == bankKey(o.bank))
                a.label,
          ],
          minSpendPaise: o.minTxnPaise,
          maxDiscountPaise: o.maxPaise,
          sourceUrl: o.source.url,
          checkedAt: o.source.verifiedAt,
        ),
      );
    }
    out.sort((a, b) => a.validTo.compareTo(b.validTo));
    return out;
  }

  @override
  Stream<InsightsSummary> watchInsights(Period period) => _watch(() async {
    final now = _clock();
    final from = switch (period) {
      Period.month => DateTime(now.year, now.month),
      Period.quarter => calendarQuarter(now).start,
      Period.year => DateTime(now.year),
    };
    final rows =
        (await (db.select(
              db.payments,
            )..where((p) => p.excluded.equals(false))).get())
            .where((p) => !p.at.isBefore(from))
            .toList();
    final spends = rows.where((p) => p.direction == 'spend').toList();
    final refundsPaise = rows
        .where((p) => p.direction != 'spend')
        .fold(0, (a, p) => a + p.amountPaise);
    final w = await wallet();
    final labels = {for (final c in w.cards) c.id: c.label};
    for (final a in w.accounts) {
      for (final k in [
        MethodKind.upiFromAccount,
        MethodKind.debitCard,
        MethodKind.netBanking,
      ]) {
        labels[accountMethodId(a, k)] = a.label;
      }
    }
    final byCategory = <SpendCategory, int>{};
    final byCard = <String, int>{};
    for (final p in spends) {
      final cat = SpendCategory.values.byName(p.category);
      byCategory[cat] = (byCategory[cat] ?? 0) + p.amountPaise;
      final label = labels[p.methodId] ?? 'Removed card';
      byCard[label] = (byCard[label] ?? 0) + p.amountPaise;
    }
    final grossSpend = spends.fold(0, (a, p) => a + p.amountPaise);
    return InsightsSummary(
      period: period,
      spendPaise: max(0, grossSpend - refundsPaise),
      rewardsPaise: spends.fold(0, (a, p) => a + p.rewardsPaise),
      savedPaise: spends.fold(0, (a, p) => a + _saved(p)),
      missedPaise: spends.fold(
        0,
        (a, p) => a + (p.bestValuePaise - p.usedValuePaise).clamp(0, 1 << 40),
      ),
      byCategory: byCategory,
      byCard: byCard,
      atRiskPaise: await atRiskAt(now),
      extraDaysToPay: spends.fold(0, (a, p) => a + p.extraDays),
    );
  });

  /// Card checkup: fees not on track to be waived + milestone value off pace.
  @override
  Future<int> atRiskAt(DateTime now) async {
    final w = await wallet();
    final s = await tracker();
    final c = await catalogue.current();
    var risk = 0;
    for (final card in w.cards) {
      final rules = c.card(card.catalogueCardId, at: now);
      if (rules == null) continue;
      final statuses = milestoneStatuses(card, s, c, now);
      for (var i = 0; i < rules.milestones.length; i++) {
        final st = statuses[i];
        if (!st.onTrack && !st.isComplete) {
          risk += rules.milestones[i].valuePaise ?? 0;
        }
      }
      if (statuses.length > rules.milestones.length) {
        final fee = statuses.last;
        if (!fee.onTrack && !fee.isComplete) {
          risk += rules.fee.annualPaise ?? 0;
        }
      }
    }
    return risk;
  }

  // --- account and usage (SPEC §1.4) ---

  late final Usage usage = Usage(
    db,
    server: isDemo ? '' : usageServer,
    clock: _clock,
    version: () async {
      try {
        return await entry.version();
      } on Object {
        return null; // no platform channel (tests)
      }
    },
    queueFile: usageQueue,
  );

  @override
  Future<bool> accountsAvailable() async => usage.available;
  @override
  Stream<ClutchAccount?> watchAccount() => _watch(usage.account);
  @override
  Future<void> signIn(String email, {required bool shareUsage}) =>
      usage.signIn(email, shareUsage: shareUsage);
  @override
  Future<void> signOut() => usage.signOut();
  @override
  Future<void> setUsageSharing(bool on) => usage.setSharing(on);
  @override
  Future<void> deleteAccount() => usage.deleteAccount();
  @override
  Future<List<String>> usageWaiting() => usage.waiting();

  /// On opening the app: how far setup got and how many suggestions were shown
  /// and followed so far, as running totals. Then sends what is waiting.
  Future<void> reportUsage() async {
    if ((await usage.account())?.sharesUsage == true) {
      await usage.log(UsageKind.open, 'app');
      final cards = await db.select(db.cards).get();
      Future<void> step(String name, bool done) =>
          done ? usage.log(UsageKind.setup, name) : Future.value();
      await step('card_added', cards.isNotEmpty);
      await step('default_card', cards.any((c) => c.isDefault));
      await step('sms_read', (await db.select(db.smsSeen).get()).isNotEmpty);
      await step(
        'spent_so_far',
        (await db.select(db.spendStarts).get()).isNotEmpty,
      );
      final shown = (await db.select(db.suggestions).get()).length;
      // Payments read from SMS had no suggestion (best value 0).
      final followed = (await db.select(db.payments).get())
          .where(
            (p) => p.bestValuePaise > 0 && p.usedValuePaise >= p.bestValuePaise,
          )
          .length;
      await usage.log(UsageKind.suggestions, 'shown', count: shown);
      await usage.log(UsageKind.suggestions, 'followed', count: followed);
    }
    await usage.flush();
  }

  @override
  Future<PilotStats> pilotStats() async {
    final now = _clock();
    final shown = await db.select(db.suggestions).get();
    final paid = await db.select(db.payments).get();
    final cards = await db.select(db.cards).get();
    final weekAgo = now.subtract(const Duration(days: 7));
    final days = {for (final s in shown) dateOnly(s.at)};
    return PilotStats(
      checksLast7Days: shown.where((s) => !s.at.isBefore(weekAgo)).length,
      suggestionsShown: shown.length,
      paymentsConfirmed: paid.length,
      // Followed = paid with a method worth as much as the best one.
      suggestionsFollowed: paid
          .where((p) => p.usedValuePaise >= p.bestValuePaise)
          .length,
      cards: cards.length,
      daysActive: days.length,
      firstUsedOn: days.isEmpty
          ? null
          : days.reduce((a, b) => a.isBefore(b) ? a : b),
    );
  }

  // --- privacy ---

  static const _lockKey = 'app_lock';
  static const lockKeys = [_lockKey, 'pin', 'pin_fails', 'pin_len'];

  @override
  Future<bool> appLockEnabled() async =>
      (await (db.select(
        db.settings,
      )..where((s) => s.key.equals(_lockKey))).getSingleOrNull())?.value ==
      'on';

  @override
  Future<bool> setAppLock(bool enabled) async {
    // Prove the phone's lock works before relying on it.
    if (enabled && !await unlock()) return appLockEnabled();
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: _lockKey,
            value: enabled ? 'on' : 'off',
          ),
        );
    return enabled;
  }

  @override
  Future<bool> unlock() => _unlockDevice('Unlock Clutch');

  static const _ratingsKey = 'suggestion_ratings';

  Future<List<String>> _ratings() async {
    final row = await (db.select(
      db.settings,
    )..where((s) => s.key.equals(_ratingsKey))).getSingleOrNull();
    return row == null ? [] : (jsonDecode(row.value) as List).cast<String>();
  }

  // ponytail: the last 50 as lines in settings; the server gets only the answer.
  @override
  Future<void> rateSuggestion(
    Purchase purchase, {
    required String suggestedMethodId,
    SuggestionProblem? problem,
  }) async {
    unawaited(usage.log(UsageKind.rating, problem?.name ?? 'right'));
    final c = await catalogue.current();
    final card = (await wallet()).card(suggestedMethodId);
    // Only stores in the public catalogue are named, never a payee.
    final line = [
      _clock().toIso8601String().substring(0, 10),
      problem?.name ?? 'right',
      card?.catalogueCardId ?? suggestedMethodId.split(':').last,
      merchantIdOf(c, purchase.merchant) ?? 'other shop',
      purchase.merchant.category.name,
      'mcc ${purchase.merchant.mcc ?? '?'}',
      purchase.channel.name,
      'catalogue ${c.version}',
    ].join(' · ');
    await db.transaction(() async {
      final all = [...await _ratings(), line];
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: _ratingsKey,
              value: jsonEncode(all.skip(max(0, all.length - 50)).toList()),
            ),
          );
    });
  }

  @override
  Future<String> debugReport() async {
    final ratings = await _ratings();
    final c = await catalogue.current();
    final ds = await watchDataSources().first;
    String? appVersion;
    try {
      appVersion = await entry.version();
    } on Object {
      appVersion = null; // no platform channel (tests)
    }
    final cards = [
      for (final card in await watchCards().first)
        c.card(card.catalogueCardId) == null
            ? '${card.bank} ${card.name} (not in the catalogue: '
                  '${card.catalogueCardId})'
            : '${card.bank} ${card.name}',
    ];
    final errors = await ErrorLog.recent();
    final mail = <String>[];
    if (await gmailConnected()) {
      try {
        final token = await gmail.token(interactive: false);
        mail.addAll(
          token == null
              ? ['Gmail check: Google wants to ask again (open Settings)']
              : await gmail.probe(token).timeout(const Duration(seconds: 120)),
        );
      } on Object catch (e) {
        mail.add('Gmail check failed: ${e.runtimeType}');
      }
    }
    return [
      'Clutch ${appVersion ?? '?'} · ${Platform.operatingSystem} '
          '${ErrorLog.redact(Platform.operatingSystemVersion)} · '
          'catalogue ${ds.catalogueVersion ?? '?'}',
      'Cards: ${cards.isEmpty ? 'none' : cards.join(', ')}',
      'SMS: ${ds.sms.name} · ${ds.importedCount} read · '
          '${ds.unparsedCount} unparsed · '
          '${ds.statementImports} statements imported',
      'Gmail: ${ds.gmailConnected ? 'connected' : 'not connected'}',
      ...mail,
      ...await paymentMonths(),
      for (final a in await this.pointsAccuracy())
        'Accuracy: ${(await wallet()).card(a.cardId)?.label ?? a.cardId} '
            '${a.cycles.length} cycles · predicted ${a.predictedPoints} vs '
            'statement ${a.statementPoints} pts'
            '${a.errorBp == null ? '' : ' · ${(a.errorBp! / 100).toStringAsFixed(1)}% off'}',
      if (ratings.isNotEmpty) ...[
        'Suggestions rated (newest last):',
        ...ratings,
      ],
      if (errors.isEmpty)
        'Recent errors: none'
      else ...[
        'Recent errors (newest last):',
        ...errors.skip(errors.length > 15 ? errors.length - 15 : 0),
      ],
    ].join('\n');
  }

  /// Everything the user entered or Clutch learned. Not the public catalogue
  /// or short-lived queues (pending payments, unparsed SMS).
  List<TableInfo<Table, dynamic>> get _backedUp => [
    db.cards,
    db.accounts,
    db.payments,
    db.statements,
    db.benefitUses,
    db.spendStarts,
    db.suggestions,
    db.merchantOverrides,
    db.autopays,
    db.smsSeen, // without it, re-importing SMS after a restore double-counts
    db.seenAlerts,
    db.settings,
    db.paymentQuestions,
  ];

  /// The user's own data only: the catalogue is public and re-downloads.
  @override
  Future<String> exportBackup(String passphrase) async {
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: lastBackupKey,
            value: _clock().toIso8601String(),
          ),
        );
    final tables = <String, List<Map<String, Object?>>>{};
    for (final t in _backedUp) {
      final rows = await db
          .customSelect('SELECT * FROM "${t.actualTableName}"')
          .get();
      tables[t.actualTableName] = [
        for (final r in rows)
          // The login belongs to this phone, not to a file.
          if (r.data['key'] != Usage.accountKey) r.data,
      ];
    }
    return encryptBackup(
      jsonEncode({'version': 2, 'tables': tables}),
      passphrase,
    );
  }

  static const lastBackupKey = 'last_backup_at';
  static const _themeKey = 'theme_mode';

  @override
  Future<AppThemeMode> themeMode() async {
    final v = (await (db.select(
      db.settings,
    )..where((s) => s.key.equals(_themeKey))).getSingleOrNull())?.value;
    return AppThemeMode.values.asNameMap()[v] ?? AppThemeMode.light;
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) => db
      .into(db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(key: _themeKey, value: mode.name),
      );

  // Kept by Android (MainActivity), so the window is protected before the
  // first frame; delete-all resets it.
  @override
  Future<bool> screenshotsAllowed() async =>
      await entry.screenshotsAllowed() ?? false;

  @override
  Future<void> setScreenshotsAllowed(bool allowed) =>
      entry.setScreenshotsAllowed(allowed);

  @override
  Future<void> importBackup(String backup, String passphrase) async {
    final j = jsonDecode(
      await decryptBackup(backup, passphrase),
    ) as Map<String, dynamic>;
    final tables = j['version'] == 1
        ? _v1Tables(j)
        : (j['tables'] as Map).cast<String, dynamic>();
    // This phone's login and lock stay: a file must not switch the lock off.
    final kept = await (db.select(
      db.settings,
    )..where((s) => s.key.isIn([Usage.accountKey, ...lockKeys]))).get();
    final locked = await hasPin() || await appLockEnabled();
    await db.transaction(() async {
      for (final t in _backedUp) {
        await db.delete(t).go();
        for (final r in (tables[t.actualTableName] as List?) ?? const []) {
          // columns a newer or older schema doesn't have are skipped
          final row = {
            for (final e in (r as Map).cast<String, Object?>().entries)
              if (t.columnsByName.containsKey(e.key)) e.key: e.value,
          };
          if (row.isEmpty) continue;
          await db.customInsert(
            'INSERT INTO "${t.actualTableName}" '
            '(${row.keys.map((k) => '"$k"').join(', ')}) '
            'VALUES (${List.filled(row.length, '?').join(', ')})',
            variables: [for (final v in row.values) Variable<Object>(v)],
          );
        }
      }
      await (db.delete(db.settings)..where(
            (s) => s.key.isIn([Usage.accountKey, if (locked) ...lockKeys]),
          ))
          .go();
      for (final s in kept) {
        await db.into(db.settings).insertOnConflictUpdate(s);
      }
    });
  }

  /// Version 1 backups (0.1.0) held four tables as drift JSON; turn them into
  /// rows by round-tripping through the data classes.
  Map<String, dynamic> _v1Tables(Map<String, dynamic> j) {
    List<Map<String, dynamic>> rows(String k) =>
        ((j[k] as List?) ?? const []).cast<Map<String, dynamic>>();
    Map<String, Object?> sql(Insertable<dynamic> d) => {
      for (final e in d.toColumns(false).entries)
        e.key: (e.value as Variable).value,
    };
    return {
      db.cards.actualTableName: rows('cards')
          .map((r) => sql(Card.fromJson(r)))
          .toList(),
      db.accounts.actualTableName: rows('accounts')
          .map((r) => sql(Account.fromJson(r)))
          .toList(),
      db.payments.actualTableName: rows('payments')
          .map((r) => sql(Payment.fromJson({'tag': 'personal', ...r})))
          .toList(),
      db.merchantOverrides.actualTableName: rows('overrides')
          .map((r) => sql(MerchantOverride.fromJson(r)))
          .toList(),
    };
  }

  /// Keeps the cached catalogue: it is public data, not the user's.
  @override
  Future<void> deleteAllData() async {
    await usage.deleteAccount();
    if (await gmailConnected()) await disconnectGmail();
    // Offline: keep only what is needed to delete the server copy later.
    final leaving = await (db.select(
      db.settings,
    )..where((s) => s.key.equals(Usage.accountKey))).getSingleOrNull();
    await db.transaction(() async {
      wipes++;
      for (final t in <TableInfo<Table, dynamic>>[
        db.cards,
        db.accounts,
        db.payments,
        db.suggestions,
        db.merchantOverrides,
        db.seenAlerts,
        db.statements,
        db.benefitUses,
        db.spendStarts,
        db.settings,
        db.smsSeen,
        db.unparsedSms,
        db.pendingPayments,
        db.autopays,
        db.paymentQuestions,
      ]) {
        await db.delete(t).go();
      }
      if (leaving != null) await db.into(db.settings).insert(leaving);
    });
    try {
      await db.rotateKey(); // SPEC §8: delete-all also replaces the key
    } finally {
      await ErrorLog.clear();
      await closeStatements();
      await entry.clearFiles();
      await onDataDeleted?.call();
    }
  }

  // --- money left on the table ---

  /// A past spend as a purchase to score again. Known stores replay as online,
  /// other card spends as a card tap. Null for UPI to unknown payees: often
  /// people or small shops that take no cards.
  static Purchase? _replay(Transaction t, Catalogue c) {
    final known = findMerchant(c, name: t.merchant) != null;
    if (t.methodId.endsWith(':upi') && !known) return null;
    return Purchase(
      merchant: Merchant(
        name: t.merchant,
        category: t.category,
        mcc: t.mcc,
        confidence: 1,
      ),
      amountPaise: t.amountPaise,
      channel: known ? PayChannel.online : PayChannel.cardTap,
      at: t.at,
    );
  }

  @override
  Future<NewCards> newCards() async {
    final w = await wallet();
    final c = await catalogue.current();
    final txns = (await watchTransactions(
      const TransactionQuery(includeExcluded: false),
    ).first).where((t) => t.direction == TxnDirection.spend).toList();
    return _newCardsInBackground(
      [for (final t in txns) ?_replay(t, c)],
      w,
      c,
      _clock(),
      txns.isEmpty ? null : txns.last.at, // newest first
    );
  }

  // Static: the closure must not drag the database into the other isolate.
  static Future<NewCards> _newCardsInBackground(
    List<Purchase> spends,
    Wallet w,
    Catalogue c,
    DateTime now,
    DateTime? since,
  ) => Isolate.run(() => suggestNewCards(spends, w, c, now, since: since));

  /// Past spends replayed through the recommender: what the best of the
  /// user's methods would have earned versus what was earned.
  // ponytail: replays against today's caps and milestones, not those on the
  // day; close enough for a monthly report, exact replay if users question it.
  @override
  Stream<MissedSavingsReport> watchMissedSavings(DateTime from, DateTime to) =>
      _liveRepo(() async {
        final w = await wallet();
        final s = await tracker();
        final c = await catalogue.current();
        final txns = (await watchTransactions(
          TransactionQuery(from: from, to: to, includeExcluded: false),
        ).first).where((t) => t.direction == TxnDirection.spend).toList();
        var earned = 0, best = 0, checked = 0;
        final items = <MissedSaving>[];
        final byBest = <String, int>{};
        for (final t in txns) {
          final purchase = _replay(t, c);
          if (purchase == null) continue;
          final r = engine.recommend(purchase, w, s, c, t.at);
          checked++;
          earned += t.rewardsPaise;
          final top = max(r.best.valuePaise, t.rewardsPaise);
          best += top;
          if (r.best.methodId != t.methodId && top - t.rewardsPaise >= 100) {
            items.add(
              MissedSaving(
                transaction: t,
                usedMethodLabel: t.methodLabel ?? t.methodId,
                bestMethodLabel: r.best.label,
                earnedPaise: t.rewardsPaise,
                bestPaise: top,
                reason: r.best.reasonLines.firstOrNull ?? '',
              ),
            );
            byBest[r.best.label] =
                (byBest[r.best.label] ?? 0) + top - t.rewardsPaise;
          }
        }
        items.sort((a, b) => b.missedPaise.compareTo(a.missedPaise));
        return MissedSavingsReport(
          from: from,
          to: to,
          transactionsChecked: checked,
          earnedPaise: earned,
          bestPaise: best,
          items: items,
          byBestMethod: byBest,
        );
      });

  Stream<T> _liveRepo<T>(Future<T> Function() compute) async* {
    yield await compute();
    await for (final _ in db.tableUpdates(
      TableUpdateQuery.onAllTables([db.payments, db.cards, db.accounts]),
    )) {
      yield await compute();
    }
  }

  // --- updates and the checkout helper ---

  /// Public release feed (SPEC §9); private-repo assets would need a login.
  static const releasesApi =
      'https://api.github.com/repos/Asha0509/clutch-releases/releases/latest';

  @override
  Future<String?> appVersion() => entry.version();

  @override
  Future<bool> isLiteBuild() async => appFlavor == 'lite';

  /// A newer signed APK on the release feed, or null (none, offline, no feed).
  @override
  Future<UpdateInfo?> checkForUpdate() async {
    final current = await entry.version();
    if (current == null) return null;
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await http.getUrl(Uri.parse(releasesApi));
      req.headers.set('Accept', 'application/vnd.github+json');
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final j = jsonDecode(
        await res.transform(utf8.decoder).join(),
      ) as Map<String, dynamic>;
      final latest = (j['tag_name'] as String).replaceFirst('v', '');
      if (!isNewerVersion(latest, current)) return null;
      return UpdateInfo(
        version: latest,
        url: Uri.parse(j['html_url'] as String),
        notes: j['body'] as String?,
      );
    } on Object {
      return null;
    } finally {
      http.close();
    }
  }

  @override
  Future<void> openUpdate(UpdateInfo update) async {
    if (update.url.host == 'github.com') await openLink(update.url);
  }

  @override
  Future<bool> openLink(Uri url) async {
    if (url.scheme != 'https') return false;
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Object {
      return false; // no browser
    }
  }

  // Re-read on resume too: the user turns the service on in Android settings.
  final _checkoutChanged = StreamController<void>.broadcast();

  @override
  Stream<CheckoutHelperStatus> watchCheckoutHelper() async* {
    yield await entry.checkout() ?? const CheckoutHelperStatus();
    await for (final _ in _checkoutChanged.stream) {
      yield await entry.checkout() ?? const CheckoutHelperStatus();
    }
  }

  /// Call on app resume (the Accessibility switch lives outside the app).
  void checkoutHelperMaybeChanged() => _checkoutChanged.add(null);

  @override
  Future<void> setCheckoutApp(String packageName, bool enabled) async {
    await entry.setCheckoutApp(packageName, enabled);
    _checkoutChanged.add(null);
  }

  @override
  Future<void> openAccessibilitySettings() => entry.openAccessibility();

  /// The bubble's line per checkout store: today's best method at ₹1,000.
  /// Calls the engine directly so background refreshes never log pilot checks.
  Future<void> writeCheckoutHints() async {
    final now = _clock();
    final w = await wallet();
    final s = await tracker();
    final c = await catalogue.current();
    final hints = <String, String>{};
    for (final store in ['Amazon', 'Flipkart', 'Swiggy', 'Zomato', 'Myntra']) {
      final m = await searchStores(store);
      if (m.isEmpty) continue;
      final r = engine.recommend(
        Purchase(
          amountPaise: 100000,
          merchant: m.first,
          channel: PayChannel.online,
          at: now,
        ),
        w,
        s,
        c,
        now,
      );
      hints[store] = 'Usually best here: ${r.best.label}';
    }
    await entry.checkoutHints(hints);
  }

  @override
  Future<({String version, DateTime fetchedAt})> catalogueInfo() =>
      catalogue.info();

  // --- helpers ---

  static int _saved(Payment p) =>
      (p.usedValuePaise - p.defaultValuePaise).clamp(0, 1 << 40);

  Method? _accountMethod(Wallet w, String methodId) {
    final i = methodId.lastIndexOf(':');
    if (i < 0) return null;
    final a = w.accounts
        .where((a) => a.id == methodId.substring(0, i))
        .firstOrNull;
    if (a == null) return null;
    final kind = switch (methodId.substring(i + 1)) {
      'upi' => MethodKind.upiFromAccount,
      'debit' => MethodKind.debitCard,
      _ => MethodKind.netBanking,
    };
    return Method.account(a, kind);
  }

  Future<MilestoneStatus?> _nextMilestone(DateTime now) async {
    final w = await wallet();
    final s = await tracker();
    final c = await catalogue.current();
    return engine.closestRewards(w.cards, s, c, now).firstOrNull;
  }

  /// Best card per category today, for a typical ₹1,000 payment at a shop.
  Future<List<CategoryPick>> _picks(DateTime now) async {
    final w = await wallet();
    if (w.cards.isEmpty) return const [];
    final s = await tracker();
    final c = await catalogue.current();
    const amount = 100000;
    return [
      for (final cat in pickCategories)
        () {
          final r = engine.recommend(
            Purchase(
              amountPaise: amount,
              merchant: Merchant(name: cat.name, category: cat),
              channel: PayChannel.cardTap,
              at: now,
            ),
            Wallet(cards: w.cards),
            s,
            c,
            now,
          );
          return CategoryPick(
            category: cat,
            cardLabel: r.best.label,
            bank: r.best.bank,
            rateLabel: r.best.offerLabel != null
                ? 'Offer'
                : pctLabel(r.best.valuePaise * 10000 ~/ amount),
          );
        }(),
    ];
  }

  Future<Merchant> _withOverride(Merchant m) async {
    // The payee's UPI ID first, then its name (a category taught from a
    // transaction is keyed by merchant name).
    final keys = {_payeeKey(m), m.name.toLowerCase().trim()};
    final rows = await (db.select(
      db.merchantOverrides,
    )..where((x) => x.payeeKey.isIn(keys))).get();
    final o =
        rows.where((r) => r.payeeKey == _payeeKey(m)).firstOrNull ??
        rows.firstOrNull;
    if (o == null) return m;
    return Merchant(
      name: m.name,
      category: SpendCategory.values.byName(o.category),
      upiId: m.upiId,
      mcc: m.mcc,
      confidence: 1.0,
      isPerson: m.isPerson,
      qrAmountPaise: m.qrAmountPaise,
    );
  }

  static String _payeeKey(Merchant m) =>
      (m.upiId ?? m.name).toLowerCase().trim();

  static UserCard _card(Card r) => UserCard(
    id: r.id,
    catalogueCardId: r.catalogueCardId,
    bank: r.bank,
    name: r.name,
    last4: r.last4,
    network: CardNetwork.values.byName(r.network),
    billingDay: r.billingDay,
    dueDay: r.dueDay,
    anniversaryMonth: r.anniversaryMonth,
    isDefault: r.isDefault,
    paysInFull: r.paysInFull,
    upiLinked: r.upiLinked,
    pointsBalance: r.pointsBalance,
    conditionsOff: {
      for (final c in r.conditionsOff.split(','))
        if (c.isNotEmpty) c,
    },
  );

  static BankAccount _account(Account r) => BankAccount(
    id: r.id,
    bank: r.bank,
    label: r.label,
    hasDebitCard: r.hasDebitCard,
    upiEnabled: r.upiEnabled,
    isDefault: r.isDefault,
    accountLast4: r.accountLast4,
    debitLast4: r.debitLast4,
    debitNetwork: r.debitNetwork == null
        ? null
        : CardNetwork.values.byName(r.debitNetwork!),
    debitCatalogueId: r.debitCatalogueId,
  );

  static ConfirmedPayment _payment(Payment r) => ConfirmedPayment(
    id: r.id,
    methodId: r.methodId,
    offerId: r.offerId,
    direction: TxnDirection.values.byName(r.direction),
    purchase: Purchase(
      amountPaise: r.amountPaise,
      at: r.at,
      channel: PayChannel.values.byName(r.channel),
      isInternational: r.isInternational,
      merchant: Merchant(
        name: r.merchantName,
        category: SpendCategory.values.byName(r.category),
        upiId: r.upiId,
        mcc: r.mcc,
        confidence: r.confidence,
        isPerson: r.isPerson,
      ),
    ),
  );
}

/// "1.10.0" > "1.9.2"; ignores build suffixes ("1.2.0+5").
bool isNewerVersion(String a, String b) {
  List<int> parts(String v) =>
      v.split('+').first.split('.').map((s) => int.tryParse(s) ?? 0).toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d > 0;
  }
  return false;
}
