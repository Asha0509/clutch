import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:clutch_engine/clutch_engine.dart';
import 'package:clutch_engine/clutch_engine.dart'
    as engine
    show pointsAccuracy, renewalAdvice;
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import 'catalogue_store.dart';
import 'db.dart';
import 'platform/entry.dart';
import 'platform/error_log.dart';
import 'platform/gmail.dart';
import 'platform/sms.dart';

/// Contract v1 (SPEC) on the real database: transactions, spends,
/// subscriptions, card detail, insights, data sources and the app PIN.
///
/// SMS and statement import report "not connected" until their native side
/// lands (SPEC §10 week 2 and 4); everything else works on real data now.
mixin RealLedger {
  ClutchDb get db;
  CatalogueStore get catalogue;
  DateTime clockNow();
  Future<Wallet> wallet();

  /// All tracked payments; or only [methodId]'s around [near] (the year
  /// before it: every cap, milestone and fee-year period fits in 400 days).
  Future<TrackerState> tracker({String? methodId, DateTime? near});
  Future<List<OfferSummary>> offers({String? query});
  Future<List<MilestoneStatus>> milestones(String cardId);
  Future<List<CapStatus>> caps(String cardId);
  Future<void> setMerchantCategory(Merchant merchant, SpendCategory category);
  Future<List<BankChange>> changesAt(DateTime now);
  Future<int> atRiskAt(DateTime now);
  Future<Merchant> resolveName(String rawQr);
  SmsSource get sms;
  GmailSource get gmail;
  AppEntry get entry;
  String? get sharedStatementPath;
  Future<void> saveAccount(BankAccount account);
  set sharedStatementPath(String? path);

  /// Re-runs [compute] whenever any table changes.
  Stream<T> _live<T>(Future<T> Function() compute) async* {
    yield await compute();
    await for (final _ in db.tableUpdates()) {
      yield await compute();
    }
  }

  Future<List<Transaction>> _all() async {
    final rows = await (db.select(
      db.payments,
    )..orderBy([(p) => OrderingTerm.desc(p.at)])).get();
    final w = await wallet();
    final labels = <String, String>{};
    return [
      for (final r in rows)
        _txn(r, labels[r.methodId] ??= methodLabel(r.methodId, w)),
    ];
  }

  /// "HDFC Bank Millennia ••1234", "Savings · UPI", or for a card seen only
  /// in SMS "HDFC Bank card ••5521 (not added)".
  String methodLabel(String methodId, Wallet w) {
    final card = w.card(methodId);
    if (card != null) return '${card.label} ••${card.last4}';
    if (methodId.startsWith('unknown:')) {
      final d = _parseUnknown(methodId);
      final what = d.kind == 'card' ? 'card' : 'account';
      return '${bankForSender(d.code)} $what ••${d.last4} (not added)';
    }
    final i = methodId.lastIndexOf(':');
    final acc = i < 0
        ? null
        : w.accounts.where((a) => a.id == methodId.substring(0, i)).firstOrNull;
    if (acc == null) return methodId;
    return switch (methodId.substring(i + 1)) {
      'upi' => '${acc.label} · UPI',
      'debit' => '${acc.label} · debit card',
      _ => '${acc.label} · net banking',
    };
  }

  /// The bank behind a payment method: a card's, an account's, or an SMS
  /// sender's for one not added yet.
  static String _methodBank(String methodId, Wallet w) {
    if (methodId.startsWith('unknown:')) {
      return bankForSender(_parseUnknown(methodId).code);
    }
    final card = w.card(methodId);
    if (card != null) return card.bank;
    final i = methodId.lastIndexOf(':');
    final id = i < 0 ? methodId : methodId.substring(0, i);
    return w.accounts.where((a) => a.id == id).firstOrNull?.bank ?? methodId;
  }

  static ({String kind, String code, String last4}) _parseUnknown(String id) {
    final p = id.split(':'); // unknown:<kind>:<sender code>:<last4>
    return (
      kind: p.length > 1 ? p[1] : 'card',
      code: p.length > 2 ? p[2] : '?',
      last4: p.length > 3 ? p[3] : '?',
    );
  }

  static Transaction _txn(Payment p, [String? label]) => Transaction(
    id: p.id,
    at: p.at,
    amountPaise: p.amountPaise,
    merchant: p.merchantName,
    category: SpendCategory.values.byName(p.category),
    methodId: p.methodId,
    direction: TxnDirection.values.byName(p.direction),
    source: TxnSource.values.byName(p.source),
    rawMerchant: p.rawMerchant,
    mcc: p.mcc,
    last4: p.last4,
    refNo: p.refNo,
    excluded: p.excluded,
    splitOfId: p.splitOf,
    note: p.note,
    rewardsPaise: p.rewardsPaise,
    savedPaise: math.max(0, p.usedValuePaise - p.defaultValuePaise),
    methodLabel: label,
    tag: SpendTag.values.asNameMap()[p.tag] ?? SpendTag.personal,
    needsCheck: p.needsCheck,
    refundOfId: p.refundOf,
  );

  static bool _matches(Transaction t, TransactionQuery q) {
    if (!q.includeExcluded && t.excluded) return false;
    if (q.methodIds.isNotEmpty && !q.methodIds.contains(t.methodId)) {
      return false;
    }
    if (q.categories.isNotEmpty && !q.categories.contains(t.category)) {
      return false;
    }
    if (q.from != null && t.at.isBefore(q.from!)) return false;
    if (q.to != null && !t.at.isBefore(q.to!)) return false;
    if (q.minPaise != null && t.amountPaise < q.minPaise!) return false;
    if (q.maxPaise != null && t.amountPaise > q.maxPaise!) return false;
    final text = q.text?.trim().toLowerCase();
    if (text != null && text.isNotEmpty) {
      final hay =
          '${t.merchant} ${t.rawMerchant ?? ''} ${t.methodLabel ?? ''} ${t.note ?? ''}'
              .toLowerCase();
      if (!hay.contains(text)) return false;
    }
    return true;
  }

  // --- transactions ---

  Stream<List<Transaction>> watchTransactions(TransactionQuery query) => _live(
    () async => [
      for (final t in await _all())
        if (_matches(t, query)) t,
    ],
  );

  /// Rewards the method would earn on [t] under the rules in force then,
  /// using prior spend for caps/minimums and inferring online vs in-store.
  /// [tracked] skips re-reading every payment (batch callers pass their own).
  Future<int> _rewardsFor(Transaction t, {TrackerState? tracked}) async {
    if (t.direction != TxnDirection.spend) return 0;
    final w = await wallet();
    final c = await catalogue.current();
    Method? method;
    final card = w.card(t.methodId);
    if (card != null) {
      method = Method.card(card, c.card(card.catalogueCardId, at: t.at));
    } else if (t.methodId.endsWith(':debit')) {
      final accId = t.methodId.substring(
        0,
        t.methodId.length - ':debit'.length,
      );
      final acc = w.accounts.where((a) => a.id == accId).firstOrNull;
      final rules = acc?.debitCatalogueId == null
          ? null
          : c.card(acc!.debitCatalogueId!, at: t.at);
      if (acc != null && rules != null) {
        method = Method.debit(acc, rules);
      }
    }
    if (method == null) return 0;
    final known = findMerchant(c, name: t.merchant);
    final channel = t.methodId.endsWith(':upi')
        ? PayChannel.upiQr
        : t.methodId.endsWith(':netbanking')
        ? PayChannel.netBanking
        : known != null
        ? PayChannel.online
        : PayChannel.cardTap;
    final p = Purchase(
      amountPaise: t.amountPaise,
      merchant: Merchant(
        name: t.merchant,
        category: t.category,
        mcc: t.mcc ?? known?.mcc,
      ),
      channel: channel,
      at: t.at,
    );
    // Rewards read only this method's own payments: load those, not every
    // payment ever (an SMS import would grow with the square of its size).
    tracked ??= await tracker(methodId: t.methodId, near: t.at);
    return score(method, p, w, tracked, c, t.at).rewards;
  }

  PaymentsCompanion _row(Transaction t, int rewards) =>
      PaymentsCompanion.insert(
        id: t.id,
        at: t.at,
        amountPaise: t.amountPaise,
        merchantName: t.merchant,
        mcc: Value(t.mcc),
        category: t.category.name,
        channel: PayChannel.cardTap.name,
        methodId: t.methodId,
        usedValuePaise: 0,
        bestValuePaise: 0,
        defaultValuePaise: 0,
        rewardsPaise: rewards,
        direction: Value(t.direction.name),
        source: Value(t.source.name),
        rawMerchant: Value(t.rawMerchant),
        last4: Value(t.last4),
        refNo: Value(t.refNo),
        excluded: Value(t.excluded),
        splitOf: Value(t.splitOfId),
        note: Value(t.note),
        tag: Value(t.tag.name),
        needsCheck: Value(t.needsCheck),
        refundOf: Value(t.refundOfId),
      );

  Future<void> addTransaction(Transaction t) async {
    await db.into(db.payments).insert(_row(t, await _rewardsFor(t)));
  }

  Future<void> updateTransaction(Transaction t) async {
    final old = await (db.select(
      db.payments,
    )..where((p) => p.id.equals(t.id))).getSingleOrNull();
    if (old == null) return;
    await (db.update(db.payments)..where((p) => p.id.equals(t.id))).write(
      PaymentsCompanion(
        category: Value(t.category.name),
        methodId: Value(t.methodId),
        note: Value(t.note),
        excluded: Value(t.excluded),
        merchantName: Value(t.merchant),
      ),
    );
    if (old.category != t.category.name) {
      // Teach the categoriser: remember this merchant's category.
      await setMerchantCategory(
        Merchant(name: t.merchant, category: t.category),
        t.category,
      );
    }
  }

  Future<void> splitTransaction(
    String transactionId,
    List<int> partsPaise,
  ) async {
    final old = await (db.select(
      db.payments,
    )..where((p) => p.id.equals(transactionId))).getSingleOrNull();
    if (old == null) return;
    if (partsPaise.length < 2 ||
        partsPaise.any((p) => p <= 0) ||
        partsPaise.fold(0, (a, p) => a + p) != old.amountPaise) {
      throw ArgumentError('Parts must be positive and add up to the total');
    }
    final t = _txn(old);
    await db.transaction(() async {
      await (db.delete(
        db.payments,
      )..where((p) => p.id.equals(transactionId))).go();
      for (var i = 0; i < partsPaise.length; i++) {
        final part = Transaction(
          id: '$transactionId-$i',
          at: t.at,
          amountPaise: partsPaise[i],
          merchant: t.merchant,
          category: t.category,
          methodId: t.methodId,
          direction: t.direction,
          source: t.source,
          rawMerchant: t.rawMerchant,
          mcc: t.mcc,
          last4: t.last4,
          refNo: t.refNo,
          splitOfId: transactionId,
          note: t.note,
          tag: t.tag,
        );
        await db
            .into(db.payments)
            .insert(
              _row(part, old.rewardsPaise * partsPaise[i] ~/ old.amountPaise),
            );
      }
    });
  }

  Future<void> deleteTransaction(String transactionId) =>
      (db.delete(db.payments)..where((p) => p.id.equals(transactionId))).go();

  // --- spends, subscriptions, autopays ---

  Future<Map<String, String>> _labels() async {
    final w = await wallet();
    return {
      for (final c in w.cards) c.id: c.label,
      for (final a in w.accounts) ...{
        accountMethodId(a, MethodKind.upiFromAccount): '${a.label} · UPI',
        accountMethodId(a, MethodKind.debitCard): '${a.label} · debit card',
        accountMethodId(a, MethodKind.netBanking): '${a.label} · net banking',
      },
    };
  }

  Stream<SpendsSummary> watchSpends(DateTime from, DateTime to) => _live(
    () async {
      final all = await _all();
      // A refund counts in its purchase's period, never pushing a later
      // one below zero.
      final boughtAt = {for (final t in all) t.id: t.at};
      DateTime when(Transaction t) =>
          t.refundOfId == null ? t.at : boughtAt[t.refundOfId] ?? t.at;
      final labels = await _labels();
      final inRange = [
        for (final t in all)
          if (!t.excluded && !when(t).isBefore(from) && when(t).isBefore(to)) t,
      ];
      final spends = [
        for (final t in inRange)
          if (t.direction == TxnDirection.spend) t,
      ];
      final byCategory = <SpendCategory, int>{};
      final byMethod = <String, int>{};
      final byMethodCategory = <String, Map<SpendCategory, int>>{};
      final byMerchant = <String, (int, int)>{};
      final byMonth = <DateTime, int>{};
      // Refunds come off every split, like the total.
      for (final t in inRange) {
        final paise = t.signedPaise;
        byCategory[t.category] = (byCategory[t.category] ?? 0) + paise;
        final label = labels[t.methodId] ?? 'Removed card';
        byMethod[label] = (byMethod[label] ?? 0) + paise;
        final cats = byMethodCategory[label] ??= {};
        cats[t.category] = (cats[t.category] ?? 0) + paise;
        final m = byMerchant[t.merchant] ?? (0, 0);
        byMerchant[t.merchant] = (
          m.$1 + paise,
          m.$2 + (t.direction == TxnDirection.spend ? 1 : 0),
        );
        final month = DateTime(when(t).year, when(t).month);
        byMonth[month] = (byMonth[month] ?? 0) + paise;
      }
      // More refunded than spent (bought in an earlier period): no bar to draw.
      byCategory.removeWhere((_, v) => v <= 0);
      byMethod.removeWhere((_, v) => v <= 0);
      byMethodCategory
        ..removeWhere((k, _) => !byMethod.containsKey(k))
        ..forEach((_, cats) => cats.removeWhere((_, v) => v <= 0));
      byMerchant.removeWhere((_, v) => v.$1 <= 0);
      byMonth.updateAll((_, v) => math.max(0, v));
      final sorted = [...spends]
        ..sort((a, b) => b.amountPaise.compareTo(a.amountPaise));
      final refunds = inRange
          .where((t) => t.direction != TxnDirection.spend)
          .fold(0, (a, t) => a + t.amountPaise);
      final spent = spends.fold(0, (a, t) => a + t.amountPaise);
      final span = to.difference(from);
      final prevFrom = from.subtract(span);
      final prevInRange = [
        for (final t in all)
          if (!t.excluded &&
              !when(t).isBefore(prevFrom) &&
              when(t).isBefore(from))
            t,
      ];
      final prevSpendPaise = prevInRange.isEmpty
          ? null
          : prevInRange.fold(0, (a, t) => a + t.signedPaise);
      final subs = detectSubscriptions(all, clockNow());
      final autopays = await db.select(db.autopays).get();
      final emis = await _emis();
      final split = splitFixed(
        inRange,
        recurring: {
          for (final s in await watchSubscriptions().first)
            s.merchant.toLowerCase(),
          for (final a in autopays) a.payee.toLowerCase(),
          for (final e in emis) e.name.toLowerCase(),
        },
        chosen: await _fixedChoices(),
      );
      final byTag = <SpendTag, int>{};
      for (final t in inRange) {
        byTag[t.tag] = (byTag[t.tag] ?? 0) + t.signedPaise;
      }
      return SpendsSummary(
        from: from,
        to: to,
        // More refunded than spent (bought in an earlier period): ₹0, like the bars.
        totalPaise: math.max(0, spent - refunds),
        spentPaise: spent,
        byCategory: byCategory,
        byMethod: byMethod,
        byMonth: [
          for (final e
              in byMonth.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key)))
            MonthTotal(month: e.key, totalPaise: e.value),
        ],
        highest: sorted.take(5).toList(),
        lowest: sorted.reversed.take(5).toList(),
        topMerchants: [
          for (final e
              in byMerchant.entries.toList()
                ..sort((a, b) => b.value.$1.compareTo(a.value.$1)))
            MerchantTotal(
              merchant: e.key,
              totalPaise: e.value.$1,
              count: e.value.$2,
            ),
        ].take(5).toList(),
        subscriptionsYearlyPaise: subs.fold(0, (a, s) => a + s.yearlyCostPaise),
        autopayCount: autopays.length,
        cashWithdrawalsPaise: spends
            .where((t) => t.mcc == '6010' || t.mcc == '6011')
            .fold(0, (a, t) => a + t.amountPaise),
        refundsPaise: refunds,
        previousPeriodSpendPaise: prevSpendPaise,
        byMethodCategory: byMethodCategory,
        fixedPaise: split.fixed,
        variablePaise: split.variable,
        fixedMerchants: split.fixedMerchants,
        byTag: byTag,
        emiMonthlyPaise: emis
            .where((e) => !e.isOver(clockNow()))
            .fold(0, (a, e) => a + e.instalmentPaise),
      );
    },
  );

  // --- EMIs, tags and fixed spending ---

  static const _emisKey = 'emis';
  static const _fixedKey = 'fixed_spend';
  static const _subsAnsweredKey = 'subs_answered';

  Future<List<Emi>> _emis() async => [
    for (final m in (jsonDecode(
      await _setting(_emisKey) ?? '[]',
    ) as List).cast<Map<String, dynamic>>())
      Emi(
        id: m['id'] as String,
        name: m['name'] as String,
        instalmentPaise: m['instalmentPaise'] as int,
        instalments: m['instalments'] as int,
        firstDueOn: DateTime.parse(m['firstDueOn'] as String),
        methodId: m['methodId'] as String?,
        pricePaise: m['pricePaise'] as int?,
        feesPaise: m['feesPaise'] as int,
      ),
  ];

  Stream<List<Emi>> watchEmis() => _live(() async {
    final now = clockNow();
    DateTime order(Emi e) => e.nextDueOn(now) ?? DateTime(9999);
    return await _emis()
      ..sort((a, b) => order(a).compareTo(order(b)));
  });

  Future<void> _putEmis(List<Emi> emis) => _putSetting(
    _emisKey,
    jsonEncode([
      for (final e in emis)
        {
          'id': e.id,
          'name': e.name,
          'instalmentPaise': e.instalmentPaise,
          'instalments': e.instalments,
          'firstDueOn': dateOnly(e.firstDueOn).toIso8601String(),
          'methodId': e.methodId,
          'pricePaise': e.pricePaise,
          'feesPaise': e.feesPaise,
        },
    ]),
  );

  Future<void> saveEmi(Emi emi) async {
    if (emi.name.trim().isEmpty ||
        emi.instalmentPaise < 1 ||
        emi.instalments < 1 ||
        emi.instalments > 600 ||
        emi.feesPaise < 0 ||
        (emi.pricePaise ?? 1) < 1) {
      throw ArgumentError('EMI needs a name, an amount and 1 to 600 months');
    }
    await _putEmis([
      for (final e in await _emis())
        if (e.id != emi.id) e,
      emi,
    ]);
  }

  Future<void> removeEmi(String id) async => _putEmis([
    for (final e in await _emis())
      if (e.id != id) e,
  ]);

  Future<void> setTransactionTag(String transactionId, SpendTag tag) =>
      (db.update(db.payments)..where((p) => p.id.equals(transactionId))).write(
        PaymentsCompanion(tag: Value(tag.name)),
      );

  Future<Map<String, bool>> _fixedChoices() async =>
      (jsonDecode(await _setting(_fixedKey) ?? '{}') as Map<String, dynamic>)
          .cast<String, bool>();

  Future<void> setFixedSpend(String merchant, bool? fixed) async {
    final all = {...await _fixedChoices()};
    final key = merchant.toLowerCase();
    fixed == null ? all.remove(key) : all[key] = fixed;
    await _putSetting(_fixedKey, jsonEncode(all));
  }

  Future<void> answerSubscription(String id, {required bool stillUsing}) async {
    final all = jsonDecode(
      await _setting(_subsAnsweredKey) ?? '{}',
    ) as Map<String, dynamic>;
    all[id] = {'using': stillUsing, 'on': clockNow().toIso8601String()};
    await _putSetting(_subsAnsweredKey, jsonEncode(all));
  }

  Stream<List<Subscription>> watchSubscriptions() => _live(() async {
    final answered = jsonDecode(
      await _setting(_subsAnsweredKey) ?? '{}',
    ) as Map<String, dynamic>;
    bool? using(String id) {
      final a = answered[id] as Map<String, dynamic>?;
      if (a == null) return null;
      final days = daysBetween(DateTime.parse(a['on'] as String), clockNow());
      return days > 182 ? null : a['using'] as bool;
    }

    final hidden = ((jsonDecode(await _setting('subs_hidden') ?? '[]') as List)
        .cast<String>()
        .toSet());
    final manual = (jsonDecode(await _setting('subs_manual') ?? '[]') as List)
        .cast<Map<String, dynamic>>();
    return [
      for (final s in detectSubscriptions(await _all(), clockNow()))
        if (!hidden.contains(s.id))
          Subscription(
            id: s.id,
            merchant: s.merchant,
            amountPaise: s.amountPaise,
            cadence: s.cadence,
            nextChargeOn: s.nextChargeOn,
            methodId: s.methodId,
            lastChargedOn: s.lastChargedOn,
            category: s.category,
            cancelTip: s.cancelTip,
            stillUsing: using(s.id),
          ),
      for (final m in manual)
        Subscription(
          id: m['id'] as String,
          merchant: m['merchant'] as String,
          amountPaise: m['amountPaise'] as int,
          cadence: Cadence.values.byName(m['cadence'] as String),
          nextChargeOn: _nextOn(
            DateTime.parse(m['nextChargeOn'] as String),
            Cadence.values.byName(m['cadence'] as String),
            clockNow(),
          ),
          methodId: m['methodId'] as String,
          category: SpendCategory.values.byName(m['category'] as String),
          stillUsing: using(m['id'] as String),
        ),
    ];
  });

  /// Rolls a manual subscription's charge date forward past today.
  static DateTime _nextOn(DateTime d, Cadence c, DateTime now) {
    var next = d;
    while (next.isBefore(dateOnly(now))) {
      next = _after(next, c);
    }
    return next;
  }

  Future<void> addSubscription(Subscription s) async {
    final manual = (jsonDecode(await _setting('subs_manual') ?? '[]') as List)
      ..removeWhere((m) => (m as Map)['id'] == s.id)
      ..add({
        'id': s.id,
        'merchant': s.merchant,
        'amountPaise': s.amountPaise,
        'cadence': s.cadence.name,
        'nextChargeOn': dateOnly(s.nextChargeOn).toIso8601String(),
        'methodId': s.methodId,
        'category': s.category.name,
      });
    await _putSetting('subs_manual', jsonEncode(manual));
  }

  Future<void> removeSubscription(String id) async {
    final manual = (jsonDecode(await _setting('subs_manual') ?? '[]') as List);
    final before = manual.length;
    manual.removeWhere((m) => (m as Map)['id'] == id);
    if (manual.length != before) {
      await _putSetting('subs_manual', jsonEncode(manual));
      return;
    }
    final hidden = (jsonDecode(await _setting('subs_hidden') ?? '[]') as List)
      ..add(id);
    await _putSetting('subs_hidden', jsonEncode(hidden));
  }

  /// From mandate SMS: registrations, pre-debit notices and debits.
  Stream<List<Autopay>> watchAutopays() => _live(() async {
    final rows = await (db.select(
      db.autopays,
    )..orderBy([(a) => OrderingTerm.asc(a.payee)])).get();
    return [
      for (final r in rows)
        Autopay(
          id: r.id,
          payee: r.payee,
          methodId: r.methodId,
          maxAmountPaise: r.maxAmountPaise,
          cadence: r.cadence == null ? null : Cadence.values.byName(r.cadence!),
          nextDebitOn: r.nextDebitOn,
          registeredOn: r.registeredOn,
        ),
    ];
  });

  /// Upserts the mandate a mandate SMS is about. Debits move the next date on
  /// by the cadence, when the bank told us one.
  Future<void> _recordMandate(ParsedSms p, String methodId) async {
    final payee = p.merchant ?? p.bank ?? 'Autopay';
    final id = '$methodId|${payee.toLowerCase()}';
    final old = await (db.select(
      db.autopays,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    final cadence =
        p.cadence ??
        (old?.cadence == null ? null : Cadence.values.byName(old!.cadence!));
    final isDebit = p.kind == SmsKind.mandateDebit;
    DateTime? next = p.debitOn ?? old?.nextDebitOn;
    if (isDebit) next = cadence == null ? null : _after(p.at, cadence);
    await db
        .into(db.autopays)
        .insertOnConflictUpdate(
          AutopaysCompanion.insert(
            id: id,
            payee: payee,
            methodId: methodId,
            maxAmountPaise: Value(p.amountPaise ?? old?.maxAmountPaise),
            cadence: Value(cadence?.name),
            registeredOn: Value(
              old?.registeredOn ?? (isDebit ? null : dateOnly(p.at)),
            ),
            lastDebitOn: Value(isDebit ? p.at : old?.lastDebitOn),
            nextDebitOn: Value(next == null ? null : dateOnly(next)),
          ),
        );
  }

  static DateTime _after(DateTime t, Cadence c) => switch (c) {
    Cadence.weekly => t.add(const Duration(days: 7)),
    Cadence.monthly => DateTime(t.year, t.month + 1, t.day),
    Cadence.quarterly => DateTime(t.year, t.month + 3, t.day),
    Cadence.yearly => DateTime(t.year + 1, t.month, t.day),
  };

  // --- card detail ---

  /// Null for cards without points rules or without a comparable cycle.
  Future<PointsAccuracy?> _accuracy(
    UserCard card,
    List<Statement> statements,
    Catalogue c,
  ) async {
    final rules = c.card(card.catalogueCardId);
    if (rules == null || !rules.earn.any((r) => r.isPoints)) return null;
    final a = engine.pointsAccuracy(card, statements, await tracker(), c);
    return a.cycles.isEmpty ? null : a;
  }

  Future<List<PointsAccuracy>> pointsAccuracy() async {
    final c = await catalogue.current();
    final rows = await db.select(db.statements).get();
    final statements = [
      for (final s in rows)
        Statement(
          cardId: s.cardId,
          statementDate: s.statementDate,
          dueDate: s.dueDate,
          totalDuePaise: s.totalDuePaise,
          pointsBalance: s.pointsBalance,
        ),
    ];
    return [
      for (final card in (await wallet()).cards)
        ?await _accuracy(card, statements, c),
    ];
  }

  Stream<CardDetail> watchCardDetail(String cardId) => _live(() async {
    final now = clockNow();
    final w = await wallet();
    final card = w.card(cardId);
    if (card == null) throw StateError('No card $cardId');
    final c = await catalogue.current();
    final rules = c.card(card.catalogueCardId, at: now);
    final all = await _all();
    final cycle = statementCycle(now, card.billingDay);
    int spentIn(DateRange r) => all
        .where(
          (t) =>
              t.methodId == cardId &&
              !t.excluded &&
              r.contains(t.at) &&
              t.at.isBefore(now.add(const Duration(microseconds: 1))),
        )
        .fold(0, (a, t) => a + t.signedPaise);

    final statementRows =
        await (db.select(db.statements)
              ..where((s) => s.cardId.equals(cardId))
              ..orderBy([(s) => OrderingTerm.desc(s.statementDate)]))
            .get();
    final statements = [
      for (final s in statementRows)
        Statement(
          cardId: s.cardId,
          statementDate: s.statementDate,
          dueDate: s.dueDate,
          totalDuePaise: s.totalDuePaise,
          minDuePaise: s.minDuePaise,
          pointsBalance: s.pointsBalance,
          paidOn: s.paidOn,
        ),
    ];

    // Next due: the last closed cycle's due date if still ahead, else this cycle's.
    final closed = statementCycle(
      cycle.start.subtract(const Duration(days: 1)),
      card.billingDay,
    );
    final lastDue = dueDateFor(closed.lastDay, card);
    final dueAhead = !lastDue.isBefore(dateOnly(now));
    final unpaid = statements.where((s) => s.paidOn == null).firstOrNull;
    final points = card.pointsBalance ?? statements.firstOrNull?.pointsBalance;
    return CardDetail(
      card: card,
      nextDueDate: dueAhead ? lastDue : dueDateFor(now, card),
      duePaise:
          unpaid?.totalDuePaise ??
          (dueAhead ? spentIn(closed) : spentIn(cycle)),
      cycleStart: cycle.start,
      cycleEnd: cycle.lastDay,
      spentThisCyclePaise: spentIn(cycle),
      statements: statements,
      milestones: await milestones(cardId),
      caps: await caps(cardId),
      estimatedPoints: card.pointsBalance,
      statementPoints: statements.firstOrNull?.pointsBalance,
      pointsValuePaise: points == null || rules == null
          ? null
          : points * pointValue(rules),
      benefits: await _benefits(card, rules, all, now),
      feeDueOn: rules?.summary.asksRenewalMonth == false
          ? null
          : feeYear(now, card.anniversaryMonth).end,
      annualFeePaise: rules?.fee.annualPaise,
      rulesKnown: rules != null,
      asksRenewalMonth: rules?.summary.asksRenewalMonth ?? true,
      pointsExpiryMonths: rules?.pointsExpiryMonths,
      accuracy: await _accuracy(card, statements, c),
      changes: [
        for (final ch in await changesAt(now))
          if (ch.cardLabel == card.label) ch,
      ],
    );
  });

  Future<void> logBenefitUse(String benefitId) => db
      .into(db.benefitUses)
      .insert(
        BenefitUsesCompanion.insert(benefitId: benefitId, at: clockNow()),
      );

  /// Catalogue benefits minus the user's check-ins this period.
  Future<List<Benefit>> _benefits(
    UserCard card,
    CatalogueCard? rules,
    List<Transaction> all,
    DateTime now,
  ) async {
    if (rules == null || rules.benefits.isEmpty) return const [];
    final uses = await db.select(db.benefitUses).get();
    final since = now.subtract(const Duration(days: 90));
    final recent = all.where(
      (t) =>
          !t.excluded &&
          t.direction == TxnDirection.spend &&
          t.at.isAfter(since),
    );
    final total = recent.fold(0, (a, t) => a + t.amountPaise);
    double share(SpendCategory c) => total == 0
        ? 0
        : recent
                  .where((t) => t.category == c)
                  .fold(0, (a, t) => a + t.amountPaise) /
              total;
    int cardSpend(DateRange r) => all
        .where((t) => t.methodId == card.id && !t.excluded && r.contains(t.at))
        .fold(0, (a, t) => a + t.signedPaise);

    return [
      for (final b in rules.benefits)
        () {
          final id = '${card.id}:${b.id}';
          final range = b.period == null
              ? null
              : milestoneRange(b.period!, now, card);
          final used = uses
              .where(
                (u) =>
                    u.benefitId == id &&
                    (range == null || range.contains(u.at)),
              )
              .length;
          final unlocked =
              b.unlockSpendPaise == null ||
              range == null ||
              cardSpend(
                    milestoneRange(
                      b.period!,
                      range.start.subtract(const Duration(days: 1)),
                      card,
                    ),
                  ) >=
                  b.unlockSpendPaise!;
          final left = b.count == null ? 0 : b.count! - used;
          return Benefit(
            id: id,
            cardId: card.id,
            kind: switch (b.kind) {
              'lounge' => BenefitKind.lounge,
              'insurance' => BenefitKind.insurance,
              'movies' => BenefitKind.movies,
              'dining' => BenefitKind.dining,
              'golf' => BenefitKind.golf,
              _ => BenefitKind.other,
            },
            title: b.title,
            detail: unlocked || b.unlockSpendPaise == null
                ? b.detail
                : 'Unlocks after ₹${b.unlockSpendPaise! ~/ 100} spend in the previous period',
            entitlementCount: b.count,
            used: used,
            valuePaise: b.valuePaise,
            resetsOn: range?.lastDay,
            claimSoon:
                unlocked &&
                left > 0 &&
                range != null &&
                range.end.difference(now).inDays <= 30,
            affinity: switch (b.kind) {
              'lounge' => share(SpendCategory.travel),
              'movies' => share(SpendCategory.entertainment),
              'dining' => share(SpendCategory.dining),
              _ => 0,
            },
          );
        }(),
    ];
  }

  /// "Use it before you lose it": benefits that end within [_lastCall], only
  /// ones this person has used before or spends like someone who would.
  Future<List<ClutchAlert>> benefitAlerts(DateTime now) async {
    final c = await catalogue.current();
    final all = await _all();
    final usedBefore = {
      for (final u in await db.select(db.benefitUses).get()) u.benefitId,
    };
    return [
      for (final card in (await wallet()).cards)
        for (final b in await _benefits(
          card,
          c.card(card.catalogueCardId, at: now),
          all,
          now,
        ))
          if (b.claimSoon &&
              (b.affinity >= 0.05 || usedBefore.contains(b.id)) &&
              daysBetween(now, b.resetsOn!) <= _lastCall)
            ClutchAlert(
              id: 'benefit-${b.id}-${b.resetsOn!.toIso8601String().substring(0, 10)}',
              kind: AlertKind.pointsExpiring,
              title: '${b.title}: ${b.remaining} left on ${card.label}',
              body: switch (daysBetween(now, b.resetsOn!)) {
                0 => 'Today is the last day to use it.',
                1 => 'Use it by tomorrow or it is gone.',
                final d => 'Use it in the next $d days or it is gone.',
              },
              actionLabel: 'View card',
              deepLink: '/cards/${card.id}',
              createdAt: now,
            ),
    ];
  }

  static const _lastCall = 10;

  Future<RenewalAdvice?> renewalAdvice(String cardId) async {
    final w = await wallet();
    final card = w.card(cardId);
    if (card == null) return null;
    final c = await catalogue.current();
    final s = await tracker();
    final now = clockNow();
    // Only what can be valued and was checked in. Insurance is a cover, not a gain.
    final worth = {
      for (final b
          in c.card(card.catalogueCardId, at: now)?.benefits ??
              const <CardBenefit>[])
        if (b.kind != 'insurance') '${card.id}:${b.id}': b.valuePaise ?? 0,
    };
    final yearAgo = now.subtract(const Duration(days: 365));
    final used = (await db.select(db.benefitUses).get())
        .where((u) => u.at.isAfter(yearAgo))
        .fold(0, (a, u) => a + (worth[u.benefitId] ?? 0));
    return engine.renewalAdvice(
      card,
      s,
      w,
      c,
      now,
      since: s.payments.firstOrNull?.at, // oldest first
      benefitsUsed: used,
    );
  }

  /// A keep / waive / close line for each card whose fee is under 60 days away.
  Future<List<CardAdvice>> _renewalLines(DateTime now) async => [
    for (final card in (await wallet()).cards)
      if (await renewalAdvice(card.id) case final a?
          when daysBetween(now, a.renewsOn) <= 60)
        ?switch (a.verdict) {
          RenewalVerdict.keep => CardAdvice(
            kind: AdviceKind.keep,
            cardId: card.id,
            title: 'Keep ${card.label}',
            detail:
                'It gives you about ${formatRupees(a.worthPaise)} a year for a ${formatRupees(a.feePaise)} fee.',
          ),
          RenewalVerdict.reachWaiver => CardAdvice(
            kind: AdviceKind.moveSpend,
            cardId: card.id,
            title:
                'Spend ${formatRupees(a.leftToWaivePaise!)} more on ${card.label}',
            detail:
                'That waives its ${formatRupees(a.feePaise)} fee. Only if you would spend it anyway.',
            savesPaisePerYear: a.feePaise,
          ),
          RenewalVerdict.askOrClose => CardAdvice(
            kind: AdviceKind.downgrade,
            cardId: card.id,
            title: 'Ask to waive the fee on ${card.label}, or close it',
            detail:
                'It gives you about ${formatRupees(a.worthPaise)} a year for a ${formatRupees(a.feePaise)} fee.',
            savesPaisePerYear: -a.netPaise,
          ),
          RenewalVerdict.free || RenewalVerdict.tooEarly => null,
        },
  ];

  // --- insights ---

  // --- Bank updates feed (SPEC §1.2) ---

  static const _feedPrefsKey = 'feed_prefs';
  static const _feedHiddenKey = 'feed_hidden';
  static const _feedOpenedKey = 'feed_opened';

  Stream<BankFeed> watchBankFeed() => _live(() => feedAt(clockNow()));

  Future<BankFeed> feedAt(DateTime now) async {
    final opened = jsonDecode(
      await _setting(_feedOpenedKey) ?? '{}',
    ) as Map<String, dynamic>;
    return bankFeed(
      await catalogue.current(),
      await changesAt(now),
      await wallet(),
      await tracker(),
      now,
      prefs: await feedPrefs(),
      hiddenIds: await _hiddenFeedIds(),
      opened: {
        for (final t in FeedTopic.values) t: opened[t.name] as int? ?? 0,
      },
    );
  }

  Future<Set<String>> _hiddenFeedIds() async =>
      (jsonDecode(await _setting(_feedHiddenKey) ?? '[]') as List)
          .cast<String>()
          .toSet();

  Future<FeedPrefs> feedPrefs() async {
    final raw = await _setting(_feedPrefsKey);
    if (raw == null) return const FeedPrefs();
    final j = jsonDecode(raw) as Map<String, dynamic>;
    Set<String> strings(String k) => (j[k] as List).cast<String>().toSet();
    final topics = strings('hiddenTopics');
    return FeedPrefs(
      banks: strings('banks'),
      mutedCardIds: strings('mutedCardIds'),
      hiddenTopics: {
        for (final t in FeedTopic.values)
          if (topics.contains(t.name)) t,
      },
      notifyFromPaise: j['notifyFromPaise'] as int,
    );
  }

  Future<void> setFeedPrefs(FeedPrefs prefs) => _putSetting(
    _feedPrefsKey,
    jsonEncode({
      'banks': prefs.banks.toList(),
      'mutedCardIds': prefs.mutedCardIds.toList(),
      'hiddenTopics': [for (final t in prefs.hiddenTopics) t.name],
      'notifyFromPaise': prefs.notifyFromPaise,
    }),
  );

  Future<List<String>> feedBanks() async {
    final c = await catalogue.current();
    return {
      for (final card in c.cards) card.bank,
      for (final u in c.updates) ?u.bank,
    }.toList()..sort();
  }

  Future<void> hideFeedItem(String id, {bool hidden = true}) async {
    final ids = await _hiddenFeedIds();
    hidden ? ids.add(id) : ids.remove(id);
    await _putSetting(_feedHiddenKey, jsonEncode(ids.toList()));
  }

  Future<void> feedItemOpened(FeedItem item) => db.transaction(() async {
    final opened = jsonDecode(
      await _setting(_feedOpenedKey) ?? '{}',
    ) as Map<String, dynamic>;
    opened[item.topic.name] = (opened[item.topic.name] as int? ?? 0) + 1;
    await _putSetting(_feedOpenedKey, jsonEncode(opened));
  });

  Stream<InsightsFeed> watchInsightsFeed() => _live(() async {
    final now = clockNow();
    final since = now.subtract(const Duration(days: 90));
    final all = await _all();
    int spentAt(String merchant) => all
        .where(
          (t) =>
              !t.excluded &&
              t.direction == TxnDirection.spend &&
              !t.at.isBefore(since) &&
              t.merchant.toLowerCase() == merchant.toLowerCase(),
        )
        .fold(0, (a, t) => a + t.amountPaise);
    final w = await wallet();
    final hasWallet = w.cards.isNotEmpty || w.accounts.isNotEmpty;
    final ranked = [
      for (final o in await offers())
        if (!hasWallet || o.eligibleCardLabels.isNotEmpty)
          OfferSummary(
            id: o.id,
            merchant: o.merchant,
            bank: o.bank,
            headline: o.headline,
            validTo: o.validTo,
            eligibleCardLabels: o.eligibleCardLabels,
            minSpendPaise: o.minSpendPaise,
            maxDiscountPaise: o.maxDiscountPaise,
            sourceUrl: o.sourceUrl,
            checkedAt: o.checkedAt,
            yourSpendPaise: spentAt(o.merchant),
          ),
    ]..sort((a, b) => b.yourSpendPaise.compareTo(a.yourSpendPaise));
    final changes = await changesAt(now);
    return InsightsFeed(
      changes: changes,
      offers: ranked,
      advice: [
        ...await _renewalLines(now),
        for (final ch in changes)
          for (final a in ch.actions)
            if (a.recommended && (a.savesPaisePerYear ?? 0) > 0)
              CardAdvice(
                kind: AdviceKind.moveSpend,
                title: a.title,
                detail: ch.headline,
                savesPaisePerYear: a.savesPaisePerYear,
              ),
      ],
      atRiskPaise: await atRiskAt(now),
    );
  });

  // --- data sources: bank SMS (statements PDF lands in SPEC week 4) ---

  static const _smsSyncKey = 'sms_synced_at';

  Stream<DataSourceStatus> watchDataSources() => _live(() async {
    final all = await _all();
    final info = await catalogue.info();
    final statements = await db.select(db.statements).get();
    final synced = await _setting(_smsSyncKey);
    final gmailAt = await _setting(_gmailKey);
    return DataSourceStatus(
      sms: await sms.status(),
      lastSmsImportAt: synced == null ? null : DateTime.parse(synced),
      importedCount: all.where((t) => t.source == TxnSource.sms).length,
      unparsedCount: await db.unparsedSms.count().getSingle(),
      statementImports: statements.length,
      catalogueVersion: info.version,
      gmailConnected: gmailAt != null,
      lastGmailSyncAt: gmailAt == null || gmailAt.isEmpty
          ? null
          : DateTime.parse(gmailAt),
    );
  });

  Future<SmsAccess> requestSmsAccess() => sms.request();

  Future<void> openRestrictedSettings() => sms.openAppSettings();

  /// First run: the last [days] of bank SMS, with progress.
  /// One SMS read at a time: an import tapped while the one started on
  /// opening the app runs waits for it, instead of finding nothing new.
  Future<void>? _smsBusy;

  Future<T> _oneSmsRun<T>(Future<T> Function() run) async {
    while (_smsBusy != null) {
      await _smsBusy;
    }
    final done = Completer<void>();
    _smsBusy = done.future;
    try {
      return await run();
    } finally {
      _smsBusy = null;
      done.complete();
    }
  }

  Stream<ImportProgress> importSmsHistory({int days = 180}) async* {
    while (_smsBusy != null) {
      await _smsBusy;
    }
    final done = Completer<void>();
    _smsBusy = done.future;
    try {
      yield* _importHistory(days);
    } finally {
      _smsBusy = null;
      done.complete();
    }
  }

  Future<int> _smsPaymentCount() async {
    final n = db.payments.id.count();
    return await (db.selectOnly(db.payments)
          ..addColumns([n])
          ..where(db.payments.source.equals(TxnSource.sms.name)))
        .map((r) => r.read(n)!)
        .getSingle();
  }

  Stream<ImportProgress> _importHistory(int days) async* {
    if (await sms.status() != SmsAccess.granted) {
      yield const ImportProgress(
        scanned: 0,
        total: 0,
        transactions: 0,
        cards: 0,
        done: true,
      );
      return;
    }
    final msgs = await _bankOnly(
      await sms.inbox(clockNow().subtract(Duration(days: days))),
    );
    final r = _SmsRun(wipes);
    yield ImportProgress(
      scanned: 0,
      total: msgs.length,
      transactions: 0,
      cards: 0,
    );
    for (var i = 0; i < msgs.length; i += _smsBatch) {
      final part = msgs.sublist(i, math.min(i + _smsBatch, msgs.length));
      await _ingestBatch(part, r);
      // Messages come oldest first: if the import stops here (screen left,
      // app closed), the next sync carries on from this point.
      if (r.wipes == wipes) {
        await _putSetting(_smsSyncKey, part.last.at.toIso8601String());
      }
      yield ImportProgress(
        scanned: i + part.length,
        total: msgs.length,
        transactions: r.transactions,
        cards: r.methods.length,
      );
    }
    if (r.wipes == wipes) {
      await _putSetting(_smsSyncKey, clockNow().toIso8601String());
    }
    yield ImportProgress(
      scanned: msgs.length,
      total: msgs.length,
      transactions: r.transactions,
      cards: r.methods.length,
      done: true,
      totalPayments: await _smsPaymentCount(),
    );
  }

  /// New bank SMS since the last sync (app open and resume). Re-reads a day
  /// of overlap; the seen-hash skips repeats. Returns transactions added.
  Future<int> syncSms() async {
    if (await sms.status() != SmsAccess.granted) return 0;
    final last = await _setting(_smsSyncKey);
    // History import never finished (skipped in setup, SMS allowed later,
    // or the screen was left mid-import): run it now. It resumes from
    // where it stopped, since every batch moves the sync point.
    if (last == null) return (await importSmsHistory().last).transactions;
    return _oneSmsRun(() => _syncSince(last));
  }

  Future<int> _syncSince(String last) async {
    final since = DateTime.parse(last).subtract(const Duration(days: 1));
    final r = _SmsRun(wipes);
    final msgs = await _bankOnly(await sms.inbox(since));
    for (var i = 0; i < msgs.length; i += _smsBatch) {
      await _ingestBatch(
        msgs.sublist(i, math.min(i + _smsBatch, msgs.length)),
        r,
      );
    }
    if (r.wipes == wipes) {
      await _putSetting(_smsSyncKey, clockNow().toIso8601String());
    }
    return r.transactions;
  }

  // --- Gmail (docs/gmail-plan.md) ---

  static const _gmailKey = 'gmail_synced_at';

  /// Google's screen, then the last 180 days of bank email. False if the user
  /// said no or Google refused (only the project's test users get in).
  Future<bool> connectGmail() async {
    final token = await gmail.token(interactive: true);
    if (token == null) return false;
    await _putSetting(_gmailKey, '');
    await _syncGmail(token);
    return true;
  }

  Future<bool> gmailConnected() async => await _setting(_gmailKey) != null;

  /// New bank email since the last sync (app open and resume). Quiet: never
  /// shows Google's screen; if Google took the permission back, Gmail is
  /// marked disconnected. Returns transactions added.
  Future<int> syncGmail() async {
    if (!await gmailConnected()) return 0;
    final token = await gmail.token(interactive: false);
    if (token == null) return 0; // background engine, or asked again
    return _syncGmail(token);
  }

  /// One run at a time with SMS: app open and a background job can overlap.
  Future<int> _syncGmail(String token) => _oneSmsRun(() => _gmailRun(token));

  Future<int> _gmailRun(String token) async {
    final last = await _setting(_gmailKey);
    final since = last == null || last.isEmpty
        ? null
        : DateTime.parse(last).subtract(const Duration(days: 1));
    final started = clockNow();
    final r = _SmsRun(wipes);
    try {
      for (final m in await gmail.bankMail(token, since: since)) {
        await _ingestOne(m, r);
      }
    } on GmailAccessLost {
      await _dropSetting(_gmailKey);
      return r.transactions;
    }
    if (r.wipes == wipes) {
      await _putSetting(_gmailKey, started.toIso8601String());
    }
    return r.transactions;
  }

  /// For the debug report: payments per month, by where they came from.
  /// Counts only.
  Future<List<String>> paymentMonths() async {
    final by = <String, Map<TxnSource, int>>{};
    for (final t in await _all()) {
      final m = '${t.at.year}-${t.at.month.toString().padLeft(2, '0')}';
      final s = by.putIfAbsent(m, () => {});
      s[t.source] = (s[t.source] ?? 0) + 1;
    }
    final months = by.keys.toList()..sort();
    return [
      'Payments by month (SMS/email · statement · by hand):',
      for (final m in months)
        '  $m: ${by[m]![TxnSource.sms] ?? 0} · '
            '${by[m]![TxnSource.statement] ?? 0} · '
            '${(by[m]![TxnSource.manual] ?? 0) + (by[m]![TxnSource.clutch] ?? 0)}',
    ];
  }

  // --- savings coach (SPEC §1.6) ---

  Future<CoachState> coachTips() async {
    final off = <SpendCategory>{
      for (final r in await (db.select(
        db.settings,
      )..where((x) => x.key.like('coach_off:%'))).get())
        ?SpendCategory.values.asNameMap()[r.key.substring(10)],
    };
    return coach(
      await _all(),
      clockNow(),
      recurring: {
        for (final s in await watchSubscriptions().first)
          s.merchant.toLowerCase(),
        for (final a in await db.select(db.autopays).get())
          a.payee.toLowerCase(),
        for (final e in await _emis()) e.name.toLowerCase(),
      },
      notUseful: off,
    );
  }

  /// "Not useful" stops tips for that category; useful changes nothing.
  Future<void> answerCoachTip(String id, {required bool useful}) async {
    final parts = id.split('-');
    if (useful || parts.length < 2) return;
    await _putSetting('coach_off:${parts[1]}', clockNow().toIso8601String());
  }

  static const _smallNoticeKey = 'small_payments_notice_dismissed';

  /// Banks may stop SMS for payments of ₹500 and below from 1 January 2027
  /// (RBI/2026-27/167); email alerts stay compulsory. A line asking to
  /// connect Gmail, or null when it's connected, dismissed, or no cards yet.
  Future<String?> smallPaymentsNotice() async {
    if (await gmailConnected() || await _setting(_smallNoticeKey) != null) {
      return null;
    }
    if ((await db.select(db.cards).get()).isEmpty) return null;
    return clockNow().isBefore(DateTime(2027))
        ? 'From 1 January banks may stop SMS for payments of ₹500 and below. '
              'Connect Gmail so Clutch still sees them.'
        : 'Banks may not send SMS for payments of ₹500 and below. '
              'Connect Gmail so Clutch sees them.';
  }

  Future<void> dismissSmallPaymentsNotice() =>
      _putSetting(_smallNoticeKey, clockNow().toIso8601String());

  /// Stops reading and takes the permission back at Google. Payments already
  /// read stay.
  Future<void> disconnectGmail() async {
    final token = await gmail.token(interactive: false);
    await _dropSetting(_gmailKey);
    if (token != null) await gmail.revoke(token);
  }

  Future<void> _dropSetting(String key) =>
      (db.delete(db.settings)..where((s) => s.key.equals(key))).go();

  Future<String> unparsedSmsReport() async {
    final rows = await (db.select(
      db.unparsedSms,
    )..orderBy([(u) => OrderingTerm.desc(u.at)])).get();
    return rows
        .map((u) => '${smsSenderCode(u.sender)} | ${u.redacted}')
        .join('\n');
  }

  /// Goes up when everything is deleted: an SMS read still running stops.
  int wipes = 0;

  static const _smsBatch = 25;

  /// A phone holds thousands of shop, delivery and OTP messages from letter
  /// senders; only bank senders go further (the same test [_ingest] makes).
  Future<List<RawSms>> _bankOnly(List<RawSms> msgs) async {
    final templates = (await catalogue.current()).smsTemplates;
    return [
      for (final m in msgs)
        if (isFinancialSender(m.sender, templates: templates)) m,
    ];
  }

  /// Several messages in one database transaction (one write to storage,
  /// not one per message). If one fails, the batch is redone one by one so
  /// that message can't block the rest.
  Future<void> _ingestBatch(List<RawSms> ms, _SmsRun run) async {
    final (transactions, methods) = (run.transactions, {...run.methods});
    try {
      await db.transaction(() async {
        for (final m in ms) {
          if (run.wipes != wipes) return;
          await _ingest(m, run);
        }
      });
    } on Object {
      run
        ..transactions = transactions
        ..methods.clear()
        ..methods.addAll(methods);
      for (final m in ms) {
        await _ingestOne(m, run);
      }
    }
  }

  /// One message, all or nothing. One that fails is logged and not tried again,
  /// so it can't block the ones after it.
  Future<void> _ingestOne(RawSms m, _SmsRun run) async {
    try {
      await db.transaction(() async {
        if (run.wipes == wipes) await _ingest(m, run);
      });
    } on Object catch (e, st) {
      await ErrorLog.add(e, st);
      await db.transaction(() async {
        if (run.wipes != wipes) return;
        await db
            .into(db.smsSeen)
            .insertOnConflictUpdate(
              SmsSeenCompanion.insert(hash: await _smsHash(m)),
            );
      });
    }
  }

  static Future<String> _smsHash(RawSms m) async {
    final digest = await Sha256().hash(
      utf8.encode('${m.sender}|${m.at.millisecondsSinceEpoch}|${m.body}'),
    );
    return base64Url.encode(digest.bytes);
  }

  Future<void> _ingest(RawSms m, _SmsRun run) async {
    final c = await catalogue.current();
    if (!isFinancialSender(m.sender, templates: c.smsTemplates)) return;
    final hash = await _smsHash(m);
    final seen = await (db.select(
      db.smsSeen,
    )..where((s) => s.hash.equals(hash))).getSingleOrNull();
    if (seen != null) return;
    await db.into(db.smsSeen).insert(SmsSeenCompanion.insert(hash: hash));

    final p = parseSms(m.sender, m.body, m.at, templates: c.smsTemplates);
    if (p == null) {
      if (looksTransactional(m.body)) {
        await db
            .into(db.unparsedSms)
            .insert(
              UnparsedSmsCompanion.insert(
                sender: m.sender,
                redacted: redactSms(m.body),
                at: m.at,
              ),
            );
      }
      return;
    }
    final w = await wallet();
    final senderCode = smsSenderCode(m.sender);
    final smsBank =
        p.bank ?? bankForSender(senderCode, templates: c.smsTemplates);
    final byDigits = _matchCard(w, p.last4, smsBank);
    // A spend shows up in the list, where the user can correct it. Dates, dues
    // and points change quietly: only for a sender that speaks for that bank.
    final quiet = switch (p.kind) {
      SmsKind.statement ||
      SmsKind.dueReminder ||
      SmsKind.paymentReceived ||
      SmsKind.points => true,
      _ => false,
    };
    final card =
        quiet &&
            byDigits != null &&
            !senderSpeaksFor(
              senderCode,
              byDigits.bank,
              templates: c.smsTemplates,
            )
        ? null
        : byDigits;
    // SMS is read before cards are added: a statement of a card we don't know
    // yet waits under its "unknown" id, and [adoptDetected] moves it.
    final statementOf =
        card?.id ??
        (p.last4 == null ? null : 'unknown:card:$senderCode:${p.last4}');

    if (card != null && p.availableLimitPaise != null) {
      await _noteAvailable(card.id, p.availableLimitPaise!, p.at);
    }
    switch (p.kind) {
      case SmsKind.statement || SmsKind.dueReminder:
        if (statementOf == null || p.dueDate == null) return;
        if (p.kind == SmsKind.statement && p.totalDuePaise != null) {
          await db
              .into(db.statements)
              .insertOnConflictUpdate(
                StatementsCompanion.insert(
                  cardId: statementOf,
                  statementDate: dateOnly(p.at),
                  dueDate: dateOnly(p.dueDate!),
                  totalDuePaise: p.totalDuePaise!,
                  minDuePaise: Value(p.minDuePaise),
                ),
              );
        }
        if (card == null) return;
        // Learn the cycle from what the bank says.
        await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
          CardsCompanion(
            dueDay: Value(p.dueDate!.day),
            billingDay: p.kind == SmsKind.statement
                ? Value(p.at.day)
                : const Value.absent(),
          ),
        );
      case SmsKind.paymentReceived:
        if (card != null && p.amountPaise != null) {
          await _cardBillPaid(p.amountPaise!, p.at);
        }
        if (statementOf == null) return;
        final open =
            await (db.select(db.statements)
                  ..where(
                    (s) => s.cardId.equals(statementOf) & s.paidOn.isNull(),
                  )
                  ..orderBy([(s) => OrderingTerm.desc(s.statementDate)])
                  ..limit(1))
                .getSingleOrNull();
        if (open == null) return;
        await (db.update(db.statements)..where(
              (s) =>
                  s.cardId.equals(statementOf) &
                  s.statementDate.equals(open.statementDate),
            ))
            .write(StatementsCompanion(paidOn: Value(p.at)));
      case SmsKind.points:
        if (card == null || p.points == null) return;
        await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
          CardsCompanion(pointsBalance: Value(p.points)),
        );
      case SmsKind.upiCredit || SmsKind.accountCredit:
        // Income and P2P credits aren't spending. Money landing on a card is
        // its bill being paid: the bank account's side of it isn't either.
        if (card != null && p.amountPaise != null) {
          await _cardBillPaid(p.amountPaise!, p.at);
        }
        return;
      case SmsKind.mandate:
        await _recordMandate(p, _methodFor(p, w, card, senderCode, smsBank));
        return;
      case SmsKind.cardSpend ||
          SmsKind.cardRefund ||
          SmsKind.reversal ||
          SmsKind.upiDebit ||
          SmsKind.accountDebit ||
          SmsKind.mandateDebit:
        if (p.amountPaise == null) return;
        final methodId = _methodFor(p, w, card, senderCode, smsBank);
        final channel = isMail(m) ? 'mail' : 'sms';
        final direction = switch (p.kind) {
          SmsKind.cardRefund => TxnDirection.refund,
          SmsKind.reversal => TxnDirection.reversal,
          _ => TxnDirection.spend,
        };
        // An SMS needs the check only once any email was read.
        run.mailSeen ??= channel == 'mail' || await _anyMailRead();
        if (run.mailSeen! &&
            await _cameByOtherChannel(p, methodId, direction, channel)) {
          return;
        }
        if (p.kind == SmsKind.mandateDebit) await _recordMandate(p, methodId);
        // "Paid with …" needs a known bank, or the bank of that very card or
        // account. Anyone else's message is only listed, to be checked.
        bool speaksFor(String? bank) =>
            senderSpeaksFor(senderCode, bank ?? '', templates: c.smsTemplates);
        // A refund of the same amount doesn't confirm a payment.
        final paid = p.kind != SmsKind.cardRefund && p.kind != SmsKind.reversal;
        final confirmed = !paid
            ? null
            : await _matchPending(p, methodId, w, speaksFor) ??
                  await _confirmsClutchPayment(p, methodId, w, speaksFor);
        if (confirmed != null) {
          await _markChannel(channel, confirmed);
          run.methods.add(methodId);
          return;
        }
        final txnId = '$channel-${hash.substring(0, 22)}';
        final fromAccount =
            direction == TxnDirection.spend && _isAccountMethod(methodId);
        final billByName =
            fromAccount && _cardBillRe.hasMatch(p.merchant ?? '');
        // Only the amount says "card bill": counted so, and asked.
        final billByAmount =
            fromAccount &&
            !billByName &&
            await _billPaidNear(p.amountPaise!, p.at);
        final billPay = billByName || billByAmount;
        final norm = normaliseSmsMerchant(p.merchant ?? p.bank ?? 'Bank', c);
        final category =
            norm.known?.category ?? (await resolveName(norm.name)).category;
        await addTransaction(
          Transaction(
            id: txnId,
            at: p.at,
            amountPaise: p.amountPaise!,
            merchant: norm.name,
            rawMerchant: p.merchant,
            mcc: norm.known?.mcc,
            category: category,
            methodId: methodId,
            direction: direction,
            source: TxnSource.sms,
            last4: p.last4,
            refNo: p.refNo,
            excluded: billPay,
            note: billPay
                ? _billPayNote
                : p.generic
                ? 'Read automatically: check the details'
                : null,
          ),
        );
        await _markChannel(channel, txnId);
        await _review(txnId, billByAmount: billByAmount);
        run.transactions++;
        run.methods.add(methodId);
    }
  }

  // --- credit limit in use (idea from Oolka, tracker.md watchlist) ---
  //
  // Settings: `limit:<card>` = paise; `avl:<card>` = "<paise>|<epoch ms>",
  // the newest available limit a card SMS gave.

  Future<int?> creditLimit(String cardId) async =>
      int.tryParse(await _setting('limit:$cardId') ?? '');

  Future<void> setCreditLimit(String cardId, int? limitPaise) async {
    if (limitPaise != null && limitPaise < 0) {
      throw ArgumentError.value(limitPaise, 'limitPaise');
    }
    if (limitPaise == null) {
      await (db.delete(
        db.settings,
      )..where((s) => s.key.equals('limit:$cardId'))).go();
    } else {
      await _putSetting('limit:$cardId', '$limitPaise');
    }
  }

  Future<void> _noteAvailable(String cardId, int paise, DateTime at) async {
    final old = (await _setting('avl:$cardId'))?.split('|');
    final oldAt = old == null ? null : int.tryParse(old.last);
    if (oldAt != null && oldAt > at.millisecondsSinceEpoch) return;
    await _putSetting('avl:$cardId', '$paise|${at.millisecondsSinceEpoch}');
  }

  /// One "limit in use" alert per credit card over the line, from the newer
  /// of its last SMS available limit and its last statement's total due.
  Future<List<ClutchAlert>> limitAlerts(DateTime now) async {
    final out = <ClutchAlert>[];
    for (final card in (await wallet()).cards) {
      final limit = await creditLimit(card.id);
      if (limit == null) continue;
      (int, DateTime)? reading;
      final avl = (await _setting('avl:${card.id}'))?.split('|');
      if (avl != null && avl.length == 2) {
        final p = int.tryParse(avl.first);
        final ms = int.tryParse(avl.last);
        if (p != null && ms != null) {
          reading = (limit - p, DateTime.fromMillisecondsSinceEpoch(ms));
        }
      }
      final stmt =
          await (db.select(db.statements)
                ..where((s) => s.cardId.equals(card.id))
                ..orderBy([(s) => OrderingTerm.desc(s.statementDate)])
                ..limit(1))
              .getSingleOrNull();
      if (stmt != null &&
          (reading == null || stmt.statementDate.isAfter(reading.$2))) {
        reading = (stmt.totalDuePaise, stmt.statementDate);
      }
      if (reading == null) continue;
      final a = limitAlert(
        card: card,
        limitPaise: limit,
        usedPaise: reading.$1,
        asOf: reading.$2,
        now: now,
      );
      if (a != null) out.add(a);
    }
    return out;
  }

  // --- questions: ask instead of guessing (tagging the way Fold does) ---
  //
  // Clear cases stay automatic. A doubtful payment is counted the most likely
  // way, marked `needsCheck`, and asked about once. Answers about a payee are
  // remembered (settings `payee:<name>`) and applied to its later payments.

  static String _payeeKeyOf(String merchant) => merchant.toLowerCase().trim();
  static String _payeeRuleKey(String key) => 'payee:$key';

  static const _ownAccountNote = 'Your own account: not counted as spending';
  static const _familyNote = 'Family or friend';
  static const _categoryChoices = [
    (SpendCategory.grocery, 'Groceries'),
    (SpendCategory.dining, 'Food & dining'),
    (SpendCategory.fashion, 'Shopping'),
    (SpendCategory.electronics, 'Electronics'),
    (SpendCategory.utilities, 'Bills & recharges'),
    (SpendCategory.travel, 'Travel'),
    (SpendCategory.entertainment, 'Entertainment'),
    (SpendCategory.pharmacy, 'Health & pharmacy'),
    (SpendCategory.rent, 'Rent'),
    (SpendCategory.education, 'Education'),
    (SpendCategory.other, 'Other spending'),
  ];

  /// After an automatic payment is saved: what the user said about this
  /// payee before, else a question when Clutch isn't sure.
  Future<void> _review(String paymentId, {bool billByAmount = false}) async {
    final row = await (db.select(
      db.payments,
    )..where((p) => p.id.equals(paymentId))).getSingleOrNull();
    if (row == null) return;
    final t = _txn(row);
    if (billByAmount) {
      return _ask(PaymentQuestionKind.cardBill, t.id);
    }
    if (t.direction != TxnDirection.spend) return _linkRefund(t);
    if (t.excluded) return;
    final key = _payeeKeyOf(t.merchant);
    final rule = await _setting(_payeeRuleKey(key));
    if (rule != null) return _applyPayeeRule(key, rule);
    if ((await resolveName(t.merchant)).confidence >= 0.7) return;
    // Ask only about a payee seen more than once (founder 12-19): a one-off
    // is likely forgotten, so it stays an unidentified spend, not a question.
    final same =
        await (db.select(db.payments)..where(
              (x) =>
                  x.merchantName.lower().equals(key) &
                  x.direction.equals(TxnDirection.spend.name) &
                  x.excluded.equals(false),
            ))
            .get();
    if (same.length < 2) return;
    for (final x in same) {
      await _setPayment(x.id, const PaymentsCompanion(needsCheck: Value(true)));
    }
    await _ask(PaymentQuestionKind.whatIsPayee, t.id, data: key);
  }

  Future<void> _ask(
    PaymentQuestionKind kind,
    String paymentId, {
    String? data,
  }) async {
    await db
        .into(db.paymentQuestions)
        .insert(
          PaymentQuestionsCompanion.insert(
            id: kind == PaymentQuestionKind.whatIsPayee
                ? 'payee:$data'
                : '${kind.name}:$paymentId',
            kind: kind.name,
            paymentId: paymentId,
            data: Value(data),
            createdAt: clockNow(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _setPayment(
      paymentId,
      const PaymentsCompanion(needsCheck: Value(true)),
    );
  }

  Future<void> _setPayment(String id, PaymentsCompanion c) =>
      (db.update(db.payments)..where((p) => p.id.equals(id))).write(c);

  /// A refund: the one purchase it can be for (same shop, at least as much,
  /// in the 180 days before). Several fit: ask which.
  Future<void> _linkRefund(Transaction t) async {
    if (t.refundOfId != null || t.excluded) return;
    final fits =
        await (db.select(db.payments)
              ..where(
                (p) =>
                    p.merchantName.lower().equals(_payeeKeyOf(t.merchant)) &
                    p.direction.equals(TxnDirection.spend.name) &
                    p.excluded.equals(false) &
                    p.amountPaise.isBiggerOrEqualValue(t.amountPaise) &
                    p.at.isBetweenValues(
                      t.at.subtract(const Duration(days: 180)),
                      t.at,
                    ),
              )
              ..orderBy([(p) => OrderingTerm.desc(p.at)])
              ..limit(4))
            .get();
    if (fits.isEmpty) {
      // Bank reversals often name no shop ("₹2 credited against your recent
      // Debit Card transaction"), and may credit the account behind the card:
      // the payment of exactly that amount at the same bank in the 10 days
      // before, not refunded yet. A card check's ₹1/₹2 hold and its reversal
      // then show as one, netted.
      final same =
          await (db.select(db.payments)..where(
                (p) =>
                    p.direction.equals(TxnDirection.spend.name) &
                    p.excluded.equals(false) &
                    p.amountPaise.equals(t.amountPaise) &
                    p.at.isBetweenValues(
                      t.at.subtract(const Duration(days: 10)),
                      t.at,
                    ),
              ))
              .get();
      final refunded = {
        for (final r in await (db.select(
          db.payments,
        )..where((p) => p.refundOf.isIn([for (final x in same) x.id]))).get())
          r.refundOf,
      };
      final w = await wallet();
      final bank = _methodBank(t.methodId, w);
      fits.addAll(
        same.where(
          (x) =>
              !refunded.contains(x.id) &&
              _sameBank(_methodBank(x.methodId, w), bank),
        ),
      );
      if (fits.isEmpty) return;
    }
    if (fits.length == 1) {
      return _setPayment(
        t.id,
        PaymentsCompanion(refundOf: Value(fits.single.id)),
      );
    }
    await _ask(
      PaymentQuestionKind.refundFor,
      t.id,
      data: fits.map((f) => f.id).join(','),
    );
  }

  /// What the user said about a payee, on all its payments.
  Future<void> _applyPayeeRule(String key, String rule) async {
    final c = switch (rule) {
      'self' || 'cardbill' => PaymentsCompanion(
        excluded: const Value(true),
        needsCheck: const Value(false),
        note: Value(rule == 'self' ? _ownAccountNote : _billPayNote),
      ),
      'family' => const PaymentsCompanion(
        category: Value('other'),
        needsCheck: Value(false),
        note: Value(_familyNote),
      ),
      _ => PaymentsCompanion(
        category: Value(
          (SpendCategory.values.asNameMap()[rule.replaceFirst('cat:', '')] ??
                  SpendCategory.other)
              .name,
        ),
        needsCheck: const Value(false),
      ),
    };
    await (db.update(db.payments)..where(
          (p) =>
              p.merchantName.lower().equals(key) &
              p.direction.equals(TxnDirection.spend.name),
        ))
        .write(c);
  }

  Stream<List<PaymentQuestion>> watchPaymentQuestions() => _live(() async {
    final rows = await (db.select(
      db.paymentQuestions,
    )..orderBy([(q) => OrderingTerm.desc(q.createdAt)])).get();
    final labels = await _labels();
    final out = <PaymentQuestion>[];
    for (final q in rows) {
      final kind = PaymentQuestionKind.values.asNameMap()[q.kind];
      final p = await (db.select(
        db.payments,
      )..where((x) => x.id.equals(q.paymentId))).getSingleOrNull();
      if (kind == null || p == null) continue; // deleted since
      final amount = formatRupees(p.amountPaise);
      final on = labels[p.methodId] ?? 'your account';
      final day = _day(p.at);
      switch (kind) {
        case PaymentQuestionKind.cardBill:
          out.add(
            _q(
              q,
              kind,
              'Was $amount from $on on $day (${p.merchantName}) your credit card bill payment?',
              [('yes', 'Yes, card bill'), ('no', 'No, spending')],
              [p.id],
            ),
          );
        case PaymentQuestionKind.refundOrNot:
          final card = q.data == 'card';
          out.add(
            _q(
              q,
              kind,
              '$amount came in on $on on $day (${p.merchantName}). Was it a refund?',
              [
                ('refund', 'Yes, a refund'),
                card
                    ? ('bill', 'No, a bill payment')
                    : ('income', 'No, money I received'),
              ],
              [p.id],
            ),
          );
        case PaymentQuestionKind.refundFor:
          final ids = (q.data ?? '').split(',');
          final fits = await (db.select(
            db.payments,
          )..where((x) => x.id.isIn(ids))).get();
          out.add(
            _q(
              q,
              kind,
              'Which purchase is the $amount refund from ${p.merchantName} for?',
              [
                for (final f in fits)
                  (f.id, '${formatRupees(f.amountPaise)} on ${_day(f.at)}'),
                ('none', 'None of these'),
              ],
              [p.id],
            ),
          );
        case PaymentQuestionKind.moneyInOrOut:
          out.add(
            _q(
              q,
              kind,
              '$amount, ${p.merchantName}, on $day ($on): money in or out?',
              [('out', 'Out: I paid'), ('in', 'In: I received')],
              [p.id],
            ),
          );
        case PaymentQuestionKind.whatIsPayee:
          final key = q.data ?? _payeeKeyOf(p.merchantName);
          final open =
              await (db.select(db.payments)..where(
                    (x) =>
                        x.merchantName.lower().equals(key) &
                        x.needsCheck.equals(true) &
                        x.direction.equals(TxnDirection.spend.name),
                  ))
                  .get();
          if (open.isEmpty) continue;
          final total = open.fold(0, (a, x) => a + x.amountPaise);
          final byAccount = open.any((x) => _isAccountMethod(x.methodId));
          out.add(
            _q(
              q,
              kind,
              open.length == 1
                  ? 'What was $amount to ${p.merchantName} on $day?'
                  : 'What were your ${open.length} payments to ${p.merchantName} (${formatRupees(total)})?',
              [
                for (final (cat, label) in _categoryChoices)
                  ('cat:${cat.name}', label),
                if (byAccount) ('family', 'Family or friend'),
                if (byAccount) ('self', 'My own account'),
              ],
              [for (final x in open) x.id],
            ),
          );
      }
    }
    return out;
  });

  static PaymentQuestion _q(
    PaymentQuestionRow q,
    PaymentQuestionKind kind,
    String text,
    List<(String, String)> choices,
    List<String> ids,
  ) => PaymentQuestion(
    id: q.id,
    kind: kind,
    text: text,
    choices: [
      for (final (id, label) in choices) QuestionChoice(id: id, label: label),
    ],
    transactionIds: ids,
    at: q.createdAt,
  );

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static String _day(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  Future<void> answerPaymentQuestion(String questionId, String choiceId) async {
    final q = await (db.select(
      db.paymentQuestions,
    )..where((x) => x.id.equals(questionId))).getSingleOrNull();
    if (q == null) return;
    final kind = PaymentQuestionKind.values.asNameMap()[q.kind];
    final p = await (db.select(
      db.payments,
    )..where((x) => x.id.equals(q.paymentId))).getSingleOrNull();
    await (db.delete(
      db.paymentQuestions,
    )..where((x) => x.id.equals(questionId))).go();
    if (kind == null || p == null) return;
    const settled = PaymentsCompanion(needsCheck: Value(false));
    Future<void> drop() =>
        (db.delete(db.payments)..where((x) => x.id.equals(p.id))).go();
    switch (kind) {
      case PaymentQuestionKind.cardBill:
        if (choiceId == 'yes') {
          await _setPayment(p.id, settled);
          await _putSetting(
            _payeeRuleKey(_payeeKeyOf(p.merchantName)),
            'cardbill',
          );
        } else {
          await _setPayment(
            p.id,
            const PaymentsCompanion(
              needsCheck: Value(false),
              excluded: Value(false),
              note: Value(null),
            ),
          );
          await _review(p.id);
        }
      case PaymentQuestionKind.refundOrNot:
        switch (choiceId) {
          case 'refund':
            await _setPayment(
              p.id,
              const PaymentsCompanion(
                needsCheck: Value(false),
                excluded: Value(false),
              ),
            );
            await _linkRefund(
              _txn(
                (await (db.select(
                  db.payments,
                )..where((x) => x.id.equals(p.id))).getSingle()),
              ),
            );
          case 'bill':
            await _setPayment(
              p.id,
              PaymentsCompanion(
                needsCheck: const Value(false),
                note: const Value(_billPayNote),
              ),
            );
            await _cardBillPaid(p.amountPaise, p.at);
          default:
            await drop(); // income: not spending, not tracked
        }
      case PaymentQuestionKind.refundFor:
        await _setPayment(
          p.id,
          PaymentsCompanion(
            needsCheck: const Value(false),
            refundOf: Value(choiceId == 'none' ? null : choiceId),
          ),
        );
      case PaymentQuestionKind.moneyInOrOut:
        if (choiceId == 'out') {
          await _setPayment(
            p.id,
            const PaymentsCompanion(
              needsCheck: Value(false),
              excluded: Value(false),
            ),
          );
          await _review(p.id);
        } else {
          await drop();
        }
      case PaymentQuestionKind.whatIsPayee:
        final key = q.data ?? _payeeKeyOf(p.merchantName);
        await _putSetting(_payeeRuleKey(key), choiceId);
        if (choiceId.startsWith('cat:')) {
          final cat =
              SpendCategory.values.asNameMap()[choiceId.substring(4)] ??
              SpendCategory.other;
          await setMerchantCategory(
            Merchant(name: p.merchantName, category: cat),
            cat,
          );
        }
        await _applyPayeeRule(key, choiceId);
    }
  }

  // --- card bill payments: a transfer between the user's own accounts ---

  static const _billPayNote = 'Card bill payment: not counted as spending';
  static final _cardBillRe = RegExp(
    r'credit\s*card|\bcc\b|card\s*(bill|payment|dues)|\bcred\b|bbps|billdesk',
    caseSensitive: false,
  );
  static const _billPayDays = 3;

  static bool _isAccountMethod(String id) =>
      id.endsWith(':upi') ||
      id.endsWith(':debit') ||
      id.endsWith(':netbanking') ||
      id.startsWith('unknown:upi:') ||
      id.startsWith('unknown:netbanking:');

  static String _billKey(int paise, DateTime at) =>
      'billpay:$paise:${dateOnly(at).millisecondsSinceEpoch ~/ 86400000}';

  /// A card received [paise] at [at]: remember it, and leave a bank-account
  /// debit of the same amount a few days around it out of spending.
  Future<void> _cardBillPaid(int paise, DateTime at) async {
    await db
        .into(db.smsSeen)
        .insertOnConflictUpdate(
          SmsSeenCompanion.insert(hash: _billKey(paise, at)),
        );
    final rows =
        await (db.select(db.payments)..where(
              (x) =>
                  x.amountPaise.equals(paise) &
                  x.direction.equals(TxnDirection.spend.name) &
                  x.excluded.equals(false) &
                  x.at.isBetweenValues(
                    at.subtract(const Duration(days: _billPayDays)),
                    at.add(const Duration(days: _billPayDays)),
                  ),
            ))
            .get();
    final hit = rows.where((r) => _isAccountMethod(r.methodId)).firstOrNull;
    if (hit == null) return;
    await (db.update(db.payments)..where((x) => x.id.equals(hit.id))).write(
      const PaymentsCompanion(excluded: Value(true), note: Value(_billPayNote)),
    );
    // Matched by amount alone: ask, unless the payee says it.
    if (!_cardBillRe.hasMatch('${hit.merchantName} ${hit.rawMerchant ?? ''}')) {
      await (db.delete(db.paymentQuestions)..where(
            (q) => q.id.equals('payee:${_payeeKeyOf(hit.merchantName)}'),
          ))
          .go();
      await _ask(PaymentQuestionKind.cardBill, hit.id);
    }
  }

  /// A card statement credit worded like a payment: the bill being paid.
  static final _billWordsRe = RegExp(
    r'payment|neft|imps|rtgs|\bupi\b|bbps|autopay|e-?nach|\bcred\b|cheque|thank\s*you|billdesk|received|cash\s*deposit',
    caseSensitive: false,
  );

  Future<bool> _billPaidNear(int paise, DateTime at) async {
    final keys = [
      for (var d = -_billPayDays; d <= _billPayDays; d++)
        _billKey(paise, at.add(Duration(days: d))),
    ];
    return await (db.select(db.smsSeen)
              ..where((s) => s.hash.isIn(keys))
              ..limit(1))
            .getSingleOrNull() !=
        null;
  }

  /// A bank email, read like an SMS (sender `ML-<bank code>`).
  static bool isMail(RawSms m) => m.sender.startsWith('ML-');

  Future<void> _markChannel(String channel, String paymentId) => db
      .into(db.smsSeen)
      .insertOnConflictUpdate(
        SmsSeenCompanion.insert(hash: 'by:$channel:$paymentId'),
      );

  Future<bool> _anyMailRead() async =>
      await (db.select(db.smsSeen)
            ..where((s) => s.hash.like('by:mail:%'))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<bool> _hasChannel(String channel, String paymentId) async =>
      await (db.select(db.smsSeen)
            ..where((s) => s.hash.equals('by:$channel:$paymentId')))
          .getSingleOrNull() !=
      null;

  /// The same payment already came in by the other channel (an SMS and the
  /// bank's email about it): same method, amount and direction within 30
  /// minutes. Paired one to one, so two ₹20 teas stay two.
  Future<bool> _cameByOtherChannel(
    ParsedSms p,
    String methodId,
    TxnDirection direction,
    String channel,
  ) async {
    final rows =
        await (db.select(db.payments)..where(
              (x) =>
                  x.amountPaise.equals(p.amountPaise!) &
                  x.direction.equals(direction.name) &
                  x.at.isBetweenValues(
                    p.at.subtract(const Duration(minutes: 30)),
                    p.at.add(const Duration(minutes: 30)),
                  ),
            ))
            .get();
    rows.sort(
      (a, b) =>
          a.at.difference(p.at).abs().compareTo(b.at.difference(p.at).abs()),
    );
    final other = channel == 'mail' ? 'sms' : 'mail';
    for (final r in rows) {
      if (!_sameMethod(r.methodId, methodId)) continue;
      if (await _hasChannel(channel, r.id)) continue; // taken by another one
      // Rows from before 0.2.1 carry no mark: those came by SMS.
      final byOther =
          await _hasChannel(other, r.id) ||
          (other == 'sms' &&
              (r.id.startsWith('sms-') ||
                  (r.source == 'clutch' && r.refNo != null)));
      if (!byOther) continue;
      await _markChannel(channel, r.id);
      return true;
    }
    return false;
  }

  /// The SMS and the email may name an unknown card by different sender
  /// codes; the last 4 digits decide then.
  static bool _sameMethod(String a, String b) =>
      a == b ||
      (a.startsWith('unknown:') &&
          b.startsWith('unknown:') &&
          a.split(':').last == b.split(':').last);

  /// Last 4 digits → the user's card, else an account (its debit card or the
  /// account itself). Unknown → `unknown:kind:SENDER:last4`, so it still shows
  /// and can be adopted when the user adds that card or account.
  static String _methodFor(
    ParsedSms p,
    Wallet w,
    UserCard? card,
    String code,
    String bank,
  ) {
    if (card != null) return card.id;
    final l4 = p.last4;
    final isCard = switch (p.kind) {
      SmsKind.cardSpend || SmsKind.cardRefund || SmsKind.reversal => true,
      _ => false,
    };
    // Two accounts can share digits: the one at the sender's bank first.
    final here = w.accounts.where((a) => bankKey(a.bank) == bankKey(bank));
    for (final a in [...here, ...w.accounts]) {
      if (l4 != null && a.debitLast4 == l4) return '${a.id}:debit';
      if (l4 != null && a.accountLast4 == l4) {
        return p.kind == SmsKind.upiDebit
            ? '${a.id}:upi'
            : '${a.id}:netbanking';
      }
    }
    final kind = isCard
        ? 'card'
        : p.kind == SmsKind.upiDebit
        ? 'upi'
        : 'netbanking';
    return 'unknown:$kind:$code:${l4 ?? '????'}';
  }

  static String? _bankOf(String methodId, Wallet w) =>
      w.card(methodId)?.bank ??
      w.accounts
          .where((a) => methodId.startsWith('${a.id}:'))
          .firstOrNull
          ?.bank;

  /// Matches a card by (bank, last4) first; falls back to last4 alone only
  /// when exactly one card in the wallet ends in [last4].
  static UserCard? _matchCard(Wallet w, String? last4, String? smsBank) {
    if (last4 == null) return null;
    final byLast4 = w.cards.where((x) => x.last4 == last4).toList();
    if (byLast4.isEmpty) return null;
    if (smsBank != null) {
      final bk = bankKey(smsBank);
      final byBank = byLast4.where((x) => bankKey(x.bank) == bk).firstOrNull;
      if (byBank != null) return byBank;
    }
    return byLast4.length == 1 ? byLast4.single : null;
  }

  /// After a card or account is added: its SMS transactions move to it, with
  /// rewards re-estimated under its rules.
  Future<void> adoptDetected() async {
    final w = await wallet();
    final c = await catalogue.current();
    await _adoptStatements(w, c);
    final rows = await (db.select(
      db.payments,
    )..where((p) => p.methodId.like('unknown:%'))).get();
    if (rows.isEmpty) return;
    // Read every payment once, then keep the list in step with each move, so
    // later moves see earlier ones (caps) without N full re-reads.
    final tracked = [...(await tracker()).payments];
    await db.transaction(() async {
      for (final r in rows) {
        final d = _parseUnknown(r.methodId);
        final smsBank = bankForSender(d.code, templates: c.smsTemplates);
        String? to;
        if (d.kind == 'card') {
          to =
              _matchCard(w, d.last4, smsBank)?.id ??
              w.accounts
                  .where(
                    (a) =>
                        a.debitLast4 == d.last4 &&
                        bankKey(a.bank) == bankKey(smsBank),
                  )
                  .map((a) => '${a.id}:debit')
                  .firstOrNull ??
              w.accounts
                  .where((a) => a.debitLast4 == d.last4)
                  .map((a) => '${a.id}:debit')
                  .firstOrNull;
        } else {
          to =
              w.accounts
                  .where(
                    (a) =>
                        a.accountLast4 == d.last4 &&
                        bankKey(a.bank) == bankKey(smsBank),
                  )
                  .map((a) => '${a.id}:${d.kind}')
                  .firstOrNull ??
              w.accounts
                  .where((a) => a.accountLast4 == d.last4)
                  .map((a) => '${a.id}:${d.kind}')
                  .firstOrNull;
        }
        if (to == null) continue;
        final moved = _txn(r);
        await (db.update(db.payments)..where((p) => p.id.equals(r.id))).write(
          PaymentsCompanion(
            methodId: Value(to),
            rewardsPaise: Value(
              await _rewardsFor(
                Transaction(
                  id: moved.id,
                  at: moved.at,
                  amountPaise: moved.amountPaise,
                  merchant: moved.merchant,
                  category: moved.category,
                  methodId: to,
                  direction: moved.direction,
                  mcc: moved.mcc,
                ),
                tracked: TrackerState(payments: tracked),
              ),
            ),
          ),
        );
        final i = tracked.indexWhere((p) => p.id == r.id);
        if (i >= 0) {
          final old = tracked[i];
          tracked[i] = ConfirmedPayment(
            id: old.id,
            purchase: old.purchase,
            methodId: to,
            offerId: old.offerId,
            direction: old.direction,
          );
        }
      }
    });
  }

  /// Statements that arrived by SMS before their card was added. The newest
  /// one also sets the card's billing and due day.
  Future<void> _adoptStatements(Wallet w, Catalogue c) async {
    final waiting =
        await (db.select(db.statements)
              ..where((s) => s.cardId.like('unknown:%'))
              ..orderBy([(s) => OrderingTerm.asc(s.statementDate)]))
            .get();
    await db.transaction(() async {
      for (final s in waiting) {
        final d = _parseUnknown(s.cardId);
        final card = _matchCard(
          w,
          d.last4,
          bankForSender(d.code, templates: c.smsTemplates),
        );
        if (card == null ||
            !senderSpeaksFor(d.code, card.bank, templates: c.smsTemplates)) {
          continue;
        }
        await (db.delete(db.statements)..where(
              (x) =>
                  x.cardId.equals(s.cardId) &
                  x.statementDate.equals(s.statementDate),
            ))
            .go();
        // A statement already there (from its PDF) knows more: keep it.
        await db
            .into(db.statements)
            .insert(
              s.copyWith(cardId: card.id),
              mode: InsertMode.insertOrIgnore,
            );
        final newer =
            await (db.select(db.statements)
                  ..where(
                    (x) =>
                        x.cardId.equals(card.id) &
                        x.statementDate.isBiggerThanValue(s.statementDate),
                  )
                  ..limit(1))
                .get();
        if (newer.isNotEmpty) continue;
        await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
          CardsCompanion(
            billingDay: Value(s.statementDate.day),
            dueDay: Value(s.dueDate.day),
          ),
        );
      }
    });
  }

  static const _dismissedKey = 'dismissed_detected';

  Stream<List<DetectedMethod>> watchDetectedMethods() => _live(() async {
    final dismissed = (await _setting(_dismissedKey) ?? '').split(',');
    final rows = await (db.select(
      db.payments,
    )..where((p) => p.methodId.like('unknown:%'))).get();
    final c = await catalogue.current();
    final bills = {
      for (final s
          in await (db.select(db.statements)
                ..where((s) => s.cardId.like('unknown:%'))
                ..orderBy([(s) => OrderingTerm.asc(s.statementDate)]))
              .get())
        s.cardId: s, // the newest wins
    };
    final groups = <String, List<Payment>>{};
    for (final r in rows) {
      if (!dismissed.contains(r.methodId)) {
        (groups[r.methodId] ??= []).add(r);
      }
    }
    return [
      for (final e in groups.entries)
        () {
          final d = _parseUnknown(e.key);
          final bank = bankForSender(d.code, templates: c.smsTemplates);
          return DetectedMethod(
            id: e.key,
            bank: bank,
            last4: d.last4,
            kind: d.kind == 'card' ? DetectedKind.card : DetectedKind.account,
            transactionCount: e.value.length,
            spendPaise: e.value
                .where((r) => r.direction == 'spend')
                .fold(0, (a, r) => a + r.amountPaise),
            lastSeen: e.value
                .map((r) => r.at)
                .reduce((a, b) => a.isAfter(b) ? a : b),
            billingDay: bills[e.key]?.statementDate.day,
            dueDay: bills[e.key]?.dueDate.day,
            catalogueMatches: d.kind != 'card'
                ? const []
                : [
                    for (final card in c.currentCards())
                      if (bankKey(card.bank) == bankKey(bank)) card.summary,
                  ],
          );
        }(),
    ]..sort((a, b) => b.spendPaise.compareTo(a.spendPaise));
  });

  Future<void> dismissDetectedMethod(String id) async {
    final now = await _setting(_dismissedKey);
    await _putSetting(_dismissedKey, now == null ? id : '$now,$id');
  }

  /// A payment Clutch started (same amount, within 10 min, not yet matched)
  /// gets the bank's details instead of a second row.
  Future<String?> _confirmsClutchPayment(
    ParsedSms p,
    String methodId,
    Wallet w,
    bool Function(String? bank) speaksFor,
  ) async {
    final lo = p.at.subtract(const Duration(minutes: 10));
    final hi = p.at.add(const Duration(minutes: 10));
    final match =
        await (db.select(db.payments)
              ..where(
                (x) =>
                    x.source.equals('clutch') &
                    x.refNo.isNull() &
                    x.amountPaise.equals(p.amountPaise!) &
                    x.at.isBetweenValues(lo, hi),
              )
              ..limit(1))
            .getSingleOrNull();
    if (match == null) return null;
    final named = methodId.startsWith('unknown:') ? match.methodId : methodId;
    if (!speaksFor(_bankOf(named, w))) return null;
    await (db.update(db.payments)..where((x) => x.id.equals(match.id))).write(
      PaymentsCompanion(
        last4: Value(p.last4),
        refNo: Value(p.refNo ?? 'sms'),
        rawMerchant: Value(p.merchant),
        methodId: methodId.startsWith('unknown:')
            ? const Value.absent()
            : Value(methodId),
      ),
    );
    return match.id;
  }

  Future<String?> _setting(String key) async => (await (db.select(
    db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _putSetting(String key, String value) => db
      .into(db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  /// The picked/shared PDF, kept while the user types its password.
  String? _statementPdf;

  /// Reads a statement PDF: its summary becomes the card's statement (cycle
  /// and due date), its lines become transactions unless an SMS already
  /// recorded the same amount that day. The PDF is deleted afterwards; the
  /// password is saved per card (inside the app's database) for next month.
  Future<int> pickAndImportStatement({String? cardId, String? password}) async {
    final path = _statementPdf ??= await entry.pickPdf();
    if (path == null) return 0;
    final w = await wallet();
    password ??= cardId == null ? null : await _setting('pdfpw:$cardId');
    final String text;
    try {
      text = await entry.pdfText(path, password: password);
    } on FormatException {
      rethrow; // keep the file: the UI asks for the password and calls again
    } catch (_) {
      _statementPdf = null;
      await entry.deletePdf(path);
      rethrow;
    }
    _statementPdf = null;
    await entry.deletePdf(path);
    final s = parseStatementText(text, now: clockNow());
    final card =
        w.cards.where((c) => c.id == cardId).firstOrNull ??
        w.cards.where((c) => c.last4 == s.last4).firstOrNull;
    if (card == null) throw StateError('Which card is this statement for?');
    return _importStatement(s, card, password);
  }

  // --- several statements at once ---

  /// The files of the batch on screen; [path] is null once read or dropped.
  final List<({StatementImport result, String? path})> _batch = [];

  List<StatementImport> get _results => [for (final b in _batch) b.result];

  Future<List<StatementImport>> pickStatements() async {
    final shared = sharedStatementPath; // Share → Clutch: already chosen
    sharedStatementPath = null;
    await closeStatements();
    _fromOutside = shared != null;
    final run = _run;
    final paths = shared != null ? [shared] : await entry.pickPdfs();
    return _startBatch(paths, run);
  }

  /// Statement PDFs from Gmail (last 12 months, newest 24), read like
  /// picked files: saved passwords first, the rest come back with a problem.
  /// May show Google's screen. Empty without Gmail.
  Future<List<StatementImport>> findMailStatements() async {
    if (!await gmailConnected()) return const [];
    final token = await gmail.token(interactive: true);
    if (token == null) return const [];
    await closeStatements();
    _fromOutside = false;
    final run = _run;
    final List<String> paths;
    try {
      paths = await gmail.statementPdfs(token);
    } on GmailAccessLost {
      await _dropSetting(_gmailKey);
      return const [];
    }
    return _startBatch(paths, run);
  }

  Future<List<StatementImport>> _startBatch(List<String> paths, int run) async {
    if (run != _run) {
      for (final p in paths) {
        await entry.deletePdf(p);
      }
      return const [];
    }
    for (final (i, path) in paths.indexed) {
      _batch.add((
        result: StatementImport(
          id: '$i',
          number: i + 1,
          problem: StatementProblem.unreadable,
        ),
        path: path,
      ));
    }
    for (var i = 0; run == _run && i < _batch.length; i++) {
      await _readStatement(i);
    }
    return _results;
  }

  Future<List<StatementImport>> answerStatementAccount(
    String id,
    String accountId,
  ) async {
    final i = _batch.indexWhere((b) => b.result.id == id);
    if (i < 0) return _results;
    await _readStatement(i, accountId: accountId);
    // The same account's other statements now match by its last 4.
    final run = _run;
    for (var j = 0; run == _run && j < _batch.length; j++) {
      if (j != i && _batch[j].result.problem == StatementProblem.whichCard) {
        await _readStatement(j);
      }
    }
    return _results;
  }

  Future<List<StatementImport>> answerStatement(
    String id, {
    String? cardId,
    String? password,
  }) async {
    final i = _batch.indexWhere((b) => b.result.id == id);
    if (i < 0) return _results;
    await _readStatement(i, cardId: cardId, password: password);
    if (password != null) {
      final run = _run;
      for (var j = 0; run == _run && j < _batch.length; j++) {
        if (j != i && _batch[j].result.problem == StatementProblem.password) {
          await _readStatement(j, password: password);
        }
      }
    }
    return _results;
  }

  static const _setupKey = 'setup_done';

  /// Show the setup? Not for someone who finished or skipped it, or who has
  /// only a bank account: not everyone has a credit card.
  Future<bool> needsSetup() async {
    final w = await wallet();
    return w.cards.isEmpty &&
        w.accounts.isEmpty &&
        await _setting(_setupKey) == null;
  }

  Future<void> setupDone() => _putSetting(_setupKey, '1');

  /// The file came from another app, which may have sent it by itself: nothing
  /// is saved until the user says which card it is for.
  bool _fromOutside = false;

  /// Goes up when the list is closed: whatever was still being read stops.
  int _run = 0;

  Future<void> closeStatements() async {
    _run++;
    final waiting = [?sharedStatementPath, for (final b in _batch) ?b.path];
    sharedStatementPath = null;
    _batch.clear();
    _batchPasswords.clear();
    for (final p in waiting) {
      await entry.deletePdf(p);
    }
  }

  /// Passwords typed in this batch, for a file whose card is still unknown.
  final Map<String, String> _batchPasswords = {};

  Future<void> _readStatement(
    int i, {
    String? cardId,
    String? accountId,
    String? password,
  }) async {
    final (:result, :path) = _batch[i];
    if (path == null) return;
    final run = _run;
    void done({
      String? card,
      String? accountId,
      int added = 0,
      StatementProblem? problem,
    }) {
      if (run != _run) return;
      _batch[i] = (
        result: StatementImport(
          id: result.id,
          number: result.number,
          cardId: card,
          accountId: accountId,
          added: added,
          problem: problem,
        ),
        path:
            problem == StatementProblem.password ||
                problem == StatementProblem.whichCard
            ? path
            : null,
      );
    }

    final w = await wallet();
    try {
      String? text;
      String? opened;
      for (final p in <String?>{
        password ?? _batchPasswords[path],
        null,
        for (final c in w.cards) await _setting('pdfpw:${c.id}'),
        for (final a in w.accounts) await _setting('pdfpw:${a.id}'),
      }) {
        try {
          text = await entry.pdfText(path, password: p);
          opened = p;
          break;
        } on FormatException {
          // next one
        }
      }
      if (text == null) return done(problem: StatementProblem.password);
      if (run != _run) return; // closed while it was being opened
      final acct = parseAccountStatementText(text, now: clockNow());
      if (acct != null) {
        // A bank account statement: matched by the account number's last 4.
        // From another app, nothing is saved until the user picks it.
        final fits = w.accounts
            .where((a) => a.accountLast4 == acct.accountLast4)
            .toList();
        var account = accountId != null
            ? w.accounts.where((a) => a.id == accountId).firstOrNull
            : fits.length == 1 && !_fromOutside
            ? fits.single
            : null;
        // The user's own statement for an account not added yet: add it from
        // the statement (bank from its IFSC, last 4 from its number), so the
        // import doesn't stop at "add the account first". Its SMS and emails,
        // waiting under "(not added)", move to it. Shared PDFs still ask.
        final last4 = acct.accountLast4;
        final bank = acct.bank;
        final unnumbered = bank == null
            ? const <BankAccount>[]
            : w.accounts
                  .where(
                    (a) => a.accountLast4 == null && _sameBank(a.bank, bank),
                  )
                  .toList();
        if (account == null &&
            accountId == null &&
            fits.isEmpty &&
            !_fromOutside &&
            unnumbered.length == 1) {
          account = unnumbered.single; // its number is filled in below
        } else if (account == null &&
            accountId == null &&
            fits.isEmpty &&
            unnumbered.isEmpty &&
            !_fromOutside &&
            last4 != null &&
            bank != null) {
          account = BankAccount(
            id: 'acct-${bank.toLowerCase().replaceAll(' ', '-')}-$last4',
            bank: bank,
            label: '$bank ••$last4',
            accountLast4: last4,
          );
          await saveAccount(account);
          if (run != _run) return;
        }
        final picked = account;
        if (picked == null) {
          if (opened != null) _batchPasswords[path] = opened;
          return done(problem: StatementProblem.whichCard);
        }
        account = picked;
        // Picked by hand for an account without its number yet: remember the
        // last 4, so this account's other statements match by themselves.
        if (account.accountLast4 == null) {
          await (db.update(db.accounts)..where((a) => a.id.equals(picked.id)))
              .write(AccountsCompanion(accountLast4: Value(acct.accountLast4)));
        }
        final added = await _importAccountStatement(acct, account);
        // Next month's statement opens without asking again.
        if (opened != null) await _putSetting('pdfpw:${account.id}', opened);
        done(accountId: account.id, added: added);
        if (run != _run) return;
        _batchPasswords.remove(path);
        await entry.deletePdf(path);
        return;
      }
      final s = parseStatementText(text, now: clockNow());
      await _logStatementShape(s, text);
      // Two cards can share their last 4: then ask.
      final fits = w.cards.where((c) => c.last4 == s.last4).toList();
      final card = cardId != null
          ? w.card(cardId)
          : fits.length == 1 && !_fromOutside
          ? fits.single
          : null;
      if (card == null) {
        if (opened != null) _batchPasswords[path] = opened;
        return done(problem: StatementProblem.whichCard);
      }
      final added = await _importStatement(s, card, opened);
      done(card: card.id, added: added);
    } on Object catch (e, st) {
      await ErrorLog.add(e, st);
      done(problem: StatementProblem.unreadable);
    }
    if (run != _run) return; // closed: deleted there
    _batchPasswords.remove(path);
    await entry.deletePdf(path);
  }

  /// Withdrawals become payments on the account (by UPI, debit card or
  /// transfer) unless an SMS or email already recorded the same amount that
  /// day. Deposits are income, not spending, except refunds.
  Future<int> _importAccountStatement(
    ParsedAccountStatement s,
    BankAccount account,
  ) async {
    if (s.lines.isEmpty) {
      await ErrorLog.add(
        StateError('Account statement read without payments'),
        null,
      );
    }
    final mine = {
      for (final k in [
        MethodKind.upiFromAccount,
        MethodKind.debitCard,
        MethodKind.netBanking,
      ])
        accountMethodId(account, k),
    };
    final haveCounts = <String, int>{};
    for (final t in await _all()) {
      if (!mine.contains(t.methodId)) continue;
      final key =
          '${dateOnly(t.at)}|${t.amountPaise}|${t.direction == TxnDirection.spend ? 'dr' : 'cr'}';
      haveCounts[key] = (haveCounts[key] ?? 0) + 1;
    }
    final c = await catalogue.current();
    var added = 0;
    for (final (i, l) in s.lines.indexed) {
      final known = l.directionKnown;
      final moneyIn = known && l.isCredit;
      final refund = moneyIn && _refundLineRe.hasMatch(l.description);
      // Money in from a shop is likely a refund: counted so, and asked.
      final fromShop =
          moneyIn && !refund && findMerchant(c, name: l.payee) != null;
      if (moneyIn && !refund && !fromShop) continue; // income
      final key = '${dateOnly(l.at)}|${l.amountPaise}|${moneyIn ? 'cr' : 'dr'}';
      final have = haveCounts[key] ?? 0;
      if (have > 0) {
        haveCounts[key] = have - 1;
        continue;
      }
      final methodId = accountMethodId(
        account,
        l.byDebitCard
            ? MethodKind.debitCard
            : l.byUpi
            ? MethodKind.upiFromAccount
            : MethodKind.netBanking,
      );
      final billByName =
          known && !moneyIn && _cardBillRe.hasMatch(l.description);
      final billByAmount =
          known &&
          !moneyIn &&
          !billByName &&
          await _billPaidNear(l.amountPaise, l.at);
      final billPay = billByName || billByAmount;
      final norm = normaliseSmsMerchant(l.payee, c);
      final id =
          'pdf-${account.id}-${l.at.toIso8601String().substring(0, 10)}-${l.amountPaise}-${l.description.hashCode.toUnsigned(32)}-$i';
      await addTransaction(
        Transaction(
          id: id,
          at: l.at,
          amountPaise: l.amountPaise,
          merchant: norm.name,
          rawMerchant: l.description,
          mcc: norm.known?.mcc,
          category:
              norm.known?.category ?? (await resolveName(norm.name)).category,
          methodId: methodId,
          direction: moneyIn ? TxnDirection.refund : TxnDirection.spend,
          source: TxnSource.statement,
          excluded: billPay || !known,
          note: billPay ? _billPayNote : null,
        ),
      );
      if (!known) {
        await _ask(PaymentQuestionKind.moneyInOrOut, id);
      } else if (fromShop) {
        await _ask(PaymentQuestionKind.refundOrNot, id, data: 'account');
      } else {
        await _review(id, billByAmount: billByAmount);
      }
      added++;
    }
    return added;
  }

  /// A statement missing a part goes in the debug report: which parts were
  /// found, never the text or amounts. Bank layouts are fixed from these.
  Future<void> _logStatementShape(ParsedStatement s, String text) async {
    final missing = [
      if (s.statementDate == null) 'statement date',
      if (s.dueDate == null) 'due date',
      if (s.totalDuePaise == null) 'total due',
      if (s.last4 == null) 'card digits',
      if (s.lines.isEmpty) 'payments',
    ];
    if (missing.isEmpty) return;
    await ErrorLog.add(
      StateError(
        'Statement read without ${missing.join(', ')}: '
        '${s.lines.length} payments from ${text.split('\n').length} text lines',
      ),
      null,
    );
  }

  Future<int> _importStatement(
    ParsedStatement s,
    UserCard card,
    String? password,
  ) async {
    if (password != null) await _putSetting('pdfpw:${card.id}', password);
    // Older statements fill in history; only the newest sets the card's
    // current balance and cycle.
    final isLatest =
        s.statementDate == null ||
        (await (db.select(db.statements)
                  ..where(
                    (x) =>
                        x.cardId.equals(card.id) &
                        x.statementDate.isBiggerThanValue(
                          dateOnly(s.statementDate!),
                        ),
                  )
                  ..limit(1))
                .get())
            .isEmpty;
    if (s.statementDate != null &&
        s.dueDate != null &&
        s.totalDuePaise != null) {
      await db
          .into(db.statements)
          .insertOnConflictUpdate(
            StatementsCompanion.insert(
              cardId: card.id,
              statementDate: dateOnly(s.statementDate!),
              dueDate: dateOnly(s.dueDate!),
              totalDuePaise: s.totalDuePaise!,
              minDuePaise: Value(s.minDuePaise),
              // Absent, not null: a re-import never erases a known balance.
              pointsBalance: Value.absentIfNull(s.pointsBalance),
            ),
          );
      if (isLatest) {
        await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
          CardsCompanion(
            billingDay: Value(s.statementDate!.day),
            dueDay: Value(s.dueDate!.day),
          ),
        );
      }
    }
    if (s.pointsBalance != null && isLatest) {
      await (db.update(db.cards)..where((x) => x.id.equals(card.id))).write(
        CardsCompanion(pointsBalance: Value(s.pointsBalance)),
      );
    }
    if (s.creditLimitPaise != null && isLatest) {
      await setCreditLimit(card.id, s.creditLimitPaise);
    }
    // Count existing transactions per (day, amount, direction) so two genuine
    // same-day purchases of the same amount are not falsely collapsed.
    final haveCounts = <String, int>{};
    for (final t in await _all()) {
      if (t.methodId != card.id) continue;
      final key =
          '${dateOnly(t.at)}|${t.amountPaise}|${t.direction == TxnDirection.spend ? 'dr' : 'cr'}';
      haveCounts[key] = (haveCounts[key] ?? 0) + 1;
    }
    final c = await catalogue.current();
    var added = 0;
    for (var i = 0; i < s.lines.length; i++) {
      final l = s.lines[i];
      // A credit is a refund only when it says so: bill payments are named in
      // too many ways (UPI, app, bank) to list, and must not lower spending.
      // A credit that says neither "refund" nor "payment": saved, not
      // counted, and asked about.
      var doubtful = false;
      if (l.isCredit && !_refundLineRe.hasMatch(l.description)) {
        if (l.isPayment || _billWordsRe.hasMatch(l.description)) {
          await _cardBillPaid(l.amountPaise, l.at);
          continue;
        }
        doubtful = true;
      }
      final dirKey = l.isCredit ? 'cr' : 'dr';
      final key = '${dateOnly(l.at)}|${l.amountPaise}|$dirKey';
      final remaining = haveCounts[key] ?? 0;
      if (remaining > 0) {
        haveCounts[key] = remaining - 1;
        continue;
      }
      final norm = normaliseSmsMerchant(l.description, c);
      final id =
          'pdf-${card.id}-${l.at.toIso8601String().substring(0, 10)}-${l.amountPaise}-${l.description.hashCode.toUnsigned(32)}-$i';
      await addTransaction(
        Transaction(
          id: id,
          at: l.at,
          amountPaise: l.amountPaise,
          merchant: norm.name,
          rawMerchant: l.description,
          mcc: norm.known?.mcc,
          category:
              norm.known?.category ?? (await resolveName(norm.name)).category,
          methodId: card.id,
          direction: l.isCredit ? TxnDirection.refund : TxnDirection.spend,
          source: TxnSource.statement,
          excluded: doubtful,
        ),
      );
      if (doubtful) {
        await _ask(PaymentQuestionKind.refundOrNot, id, data: 'card');
      } else {
        await _review(id);
      }
      added++;
    }
    return added;
  }

  static final _refundLineRe = RegExp(
    r'refund|revers|cashback|cash\s*back|chargeback|surcharge\s*waiver|returned|cradj',
    caseSensitive: false,
  );

  // --- payment confirmation (SPEC §4.1) ---

  Future<String> recordClutchPayment(
    Purchase purchase, {
    required String methodId,
  });

  final _confirmations = StreamController<PaymentConfirmation>.broadcast();

  Stream<PaymentConfirmation> watchConfirmations() => _confirmations.stream;

  Future<String> startPayment(
    Purchase purchase, {
    required String suggestedMethodId,
  }) async {
    final now = clockNow();
    final id = 'pending-${now.microsecondsSinceEpoch}';
    final m = purchase.merchant;
    await db
        .into(db.pendingPayments)
        .insert(
          PendingPaymentsCompanion.insert(
            id: id,
            merchantName: m.name,
            category: m.category.name,
            upiId: Value(m.upiId),
            mcc: Value(m.mcc),
            isPerson: Value(m.isPerson),
            amountPaise: purchase.amountPaise,
            channel: purchase.channel.name,
            isInternational: Value(purchase.isInternational),
            suggestedMethodId: suggestedMethodId,
            startedAt: now,
          ),
        );
    return id;
  }

  static const askAfter = Duration(minutes: 10);
  static const _forgetAfter = Duration(hours: 24);

  /// Pending payments with no SMS after 10 minutes: "Did you pay?". Re-checked
  /// every 30 s so one crosses the line without a DB change.
  Stream<List<PendingPayment>> watchPendingPayments() {
    late final StreamController<List<PendingPayment>> out;
    final subs = <StreamSubscription<Object?>>[];
    Future<void> push() async {
      final v = await _overdue();
      if (!out.isClosed) out.add(v);
    }

    out = StreamController(
      onListen: () {
        push();
        subs
          ..add(
            db
                .tableUpdates(TableUpdateQuery.onTable(db.pendingPayments))
                .listen((_) => push()),
          )
          ..add(
            Stream<void>.periodic(const Duration(seconds: 30))
                .listen((_) => push()),
          );
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  Future<List<PendingPayment>> _overdue() async {
    final now = clockNow();
    await (db.delete(db.pendingPayments)..where(
          (x) => x.startedAt.isSmallerThanValue(now.subtract(_forgetAfter)),
        ))
        .go();
    final rows =
        await (db.select(db.pendingPayments)
              ..where(
                (x) =>
                    x.startedAt.isSmallerOrEqualValue(now.subtract(askAfter)),
              )
              ..orderBy([(x) => OrderingTerm.desc(x.startedAt)]))
            .get();
    return rows.map(_pending).toList();
  }

  /// For the background "Did you pay?" notification: overdue and not yet
  /// notified, marked as notified.
  Future<List<PendingPayment>> takeOverduePayments() async {
    final due = await _overdue();
    final fresh = <PendingPayment>[];
    for (final p in due) {
      final n =
          await (db.update(db.pendingPayments)
                ..where((x) => x.id.equals(p.id) & x.notified.equals(false)))
              .write(const PendingPaymentsCompanion(notified: Value(true)));
      if (n > 0) fresh.add(p);
    }
    return fresh;
  }

  static PendingPayment _pending(PendingPaymentRow r) => PendingPayment(
    id: r.id,
    purchase: Purchase(
      merchant: Merchant(
        name: r.merchantName,
        category: SpendCategory.values.byName(r.category),
        upiId: r.upiId,
        mcc: r.mcc,
        isPerson: r.isPerson,
        confidence: 1,
      ),
      amountPaise: r.amountPaise,
      channel: PayChannel.values.byName(r.channel),
      at: r.startedAt,
      isInternational: r.isInternational,
    ),
    suggestedMethodId: r.suggestedMethodId,
    startedAt: r.startedAt,
  );

  Future<void> resolvePendingPayment(
    String id, {
    required bool paid,
    String? methodId,
  }) async {
    final row = await (db.select(
      db.pendingPayments,
    )..where((x) => x.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    await (db.delete(db.pendingPayments)..where((x) => x.id.equals(id))).go();
    if (!paid) return;
    final p = _pending(row);
    await recordClutchPayment(
      p.purchase,
      methodId: methodId ?? p.suggestedMethodId,
    );
  }

  /// An SMS for a pending payment (same amount, from 2 min before the Pay
  /// tap to 30 min after) records it under the method the bank names.
  Future<String?> _matchPending(
    ParsedSms p,
    String smsMethodId,
    Wallet w,
    bool Function(String? bank) speaksFor,
  ) async {
    if (p.amountPaise == null) return null;
    final rows =
        await (db.select(db.pendingPayments)..where(
              (x) =>
                  x.amountPaise.equals(p.amountPaise!) &
                  x.startedAt.isBetweenValues(
                    p.at.subtract(const Duration(minutes: 30)),
                    p.at.add(const Duration(minutes: 2)),
                  ),
            ))
            .get();
    if (rows.isEmpty) return null;
    rows.sort(
      (a, b) => a.startedAt
          .difference(p.at)
          .abs()
          .compareTo(b.startedAt.difference(p.at).abs()),
    );
    final row = rows.first;
    final pending = _pending(row);
    final methodId = smsMethodId.startsWith('unknown:')
        ? row.suggestedMethodId
        : smsMethodId;
    if (!speaksFor(_bankOf(methodId, w))) return null;
    final purchase = Purchase(
      merchant: pending.purchase.merchant,
      amountPaise: pending.purchase.amountPaise,
      channel: pending.purchase.channel,
      at: p.at,
      isInternational: pending.purchase.isInternational,
    );
    await (db.delete(
      db.pendingPayments,
    )..where((x) => x.id.equals(row.id))).go();
    final id = await recordClutchPayment(purchase, methodId: methodId);
    await (db.update(db.payments)..where((x) => x.id.equals(id))).write(
      PaymentsCompanion(
        last4: Value(p.last4),
        refNo: Value(p.refNo ?? 'sms'),
        rawMerchant: Value(p.merchant),
      ),
    );
    final saved = await (db.select(
      db.payments,
    )..where((x) => x.id.equals(id))).getSingle();
    _confirmations.add(
      PaymentConfirmation(
        transactionId: id,
        merchant: purchase.merchant.name,
        amountPaise: purchase.amountPaise,
        methodLabel: methodLabel(methodId, w),
        at: p.at,
        savedPaise: math.max(0, saved.usedValuePaise - saved.defaultValuePaise),
        followedSuggestion: methodId == row.suggestedMethodId,
      ),
    );
    return id;
  }

  // --- app PIN: salted PBKDF2-SHA256, stored in settings ---

  static const _pinKey = 'pin';
  static final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 60000,
    bits: 256,
  );

  Future<String?> _pinRecord() async => (await (db.select(
    db.settings,
  )..where((s) => s.key.equals(_pinKey))).getSingleOrNull())?.value;

  Future<bool> hasPin() async => await _pinRecord() != null;

  Future<void> setPin(String? pin) async {
    await (db.delete(
      db.settings,
    )..where((s) => s.key.equals(_pinFailsKey))).go();
    if (pin == null) {
      await (db.delete(
        db.settings,
      )..where((s) => s.key.isIn([_pinKey, _pinLenKey]))).go();
      return;
    }
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      throw ArgumentError('PIN must be 4–6 digits');
    }
    final rng = math.Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final hash = await (await _kdf.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    )).extractBytes();
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: _pinKey,
            value: '${base64.encode(salt)}:${base64.encode(hash)}',
          ),
        );
    await _putSetting(_pinLenKey, '${pin.length}');
  }

  static const _pinLenKey = 'pin_len';

  /// How many digits the PIN has, for the lock screen's dots. Null for a PIN
  /// set before 0.2.2 (the length wasn't kept) or when there is no PIN.
  Future<int?> pinLength() async => await _setting(_pinKey) == null
      ? null
      : int.tryParse(await _setting(_pinLenKey) ?? '');

  static const _pinFailsKey = 'pin_fails';

  /// 5 wrong PINs free, then 30 s, doubling per wrong PIN, up to 1 hour.
  /// Kept in the database, so restarting the app doesn't reset it.
  Future<({int fails, DateTime? last, int? up})> _pinFails() async {
    final v = await _setting(_pinFailsKey);
    if (v == null) return (fails: 0, last: null, up: null);
    final p = v.split(',');
    return (
      fails: int.parse(p[0]),
      last: DateTime.parse(p[1]),
      up: p.length > 2 ? int.tryParse(p[2]) : null,
    );
  }

  Future<Duration?> sinceBoot() async {
    final ms = await entry.uptime();
    return ms == null ? null : Duration(milliseconds: ms);
  }

  Future<Duration?> pinRetryIn() async {
    final f = await _pinFails();
    if (f.fails < 5 || f.last == null) return null;
    final wait = Duration(
      seconds: math.min(3600, 30 << math.min(7, f.fails - 5)),
    );
    // Time since the phone started can't be changed in its settings. After a
    // restart it begins again, and so does the wait.
    final up = await entry.uptime();
    final left = up != null && f.up != null
        ? wait - Duration(milliseconds: up >= f.up! ? up - f.up! : up)
        : f.last!.add(wait).difference(clockNow());
    return left > Duration.zero ? left : null;
  }

  Future<bool> unlockWithPin(String pin) async {
    final rec = await _pinRecord();
    if (rec == null) return false;
    // Locked out: don't even check.
    if (await pinRetryIn() != null) return false;
    final parts = rec.split(':');
    final hash = await (await _kdf.deriveKeyFromPassword(
      password: pin,
      nonce: base64.decode(parts[0]),
    )).extractBytes();
    final want = base64.decode(parts[1]);
    // Constant-time compare.
    var diff = hash.length ^ want.length;
    for (var i = 0; i < hash.length && i < want.length; i++) {
      diff |= hash[i] ^ want[i];
    }
    if (diff == 0) {
      await (db.delete(
        db.settings,
      )..where((s) => s.key.equals(_pinFailsKey))).go();
      return true;
    }
    final f = await _pinFails();
    await _putSetting(
      _pinFailsKey,
      '${f.fails + 1},${clockNow().toIso8601String()},${await entry.uptime() ?? ''}',
    );
    return false;
  }

  /// The release feed arrives with signed APKs (SPEC §9).
}

class _SmsRun {
  _SmsRun(this.wipes);
  final int wipes;
  int transactions = 0;
  final methods = <String>{};

  /// Any bank email read yet (then SMS and email may repeat a payment).
  bool? mailSeen;
}

/// "Kotak" and "Kotak Mahindra Bank" are one bank: one name's words start
/// the other's. ("Bank of Baroda" and "Bank of India" are not.)
bool _sameBank(String a, String b) {
  final x = bankKey(a).split(' '), y = bankKey(b).split(' ');
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    if (x[i] != y[i]) return false;
  }
  return n > 0 && x.first.isNotEmpty;
}
