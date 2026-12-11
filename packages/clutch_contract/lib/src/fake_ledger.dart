import 'dart:async';

import 'ledger.dart';
import 'models.dart';
import 'money.dart';

/// Illustrative ledger data for the UI (contract v1). NOT real bank data.
/// Mixed into FakeClutchRepository, which supplies [fakeNow] and [fakeCards].
mixin FakeLedger {
  DateTime get fakeNow;
  List<UserCard> get fakeCards;
  MilestoneStatus get fakeMilestone;
  MilestoneStatus get fakeCountMilestone;
  List<BankChange> get fakeChanges;
  List<OfferSummary> get fakeOffers;
  bool get withPendingPayment;

  static const _merchants = [
    ('Swiggy', SpendCategory.dining, 'c1', 480),
    ('BigBasket', SpendCategory.grocery, 'c3', 2350),
    ('Amazon', SpendCategory.electronics, 'c4', 3199),
    ('Indian Oil', SpendCategory.fuel, 'c2', 2000),
    ('Zomato', SpendCategory.dining, 'c1', 620),
    ('BESCOM', SpendCategory.utilities, 'b1:upi', 1840),
    ('Croma', SpendCategory.electronics, 'c1', 7499),
    ('Myntra', SpendCategory.fashion, 'c2', 1899),
    ('Apollo Pharmacy', SpendCategory.pharmacy, 'b1:upi', 560),
    ('Uber', SpendCategory.travel, 'c3', 340),
  ];

  late final List<Transaction> _txns = _seedTransactions();

  List<Transaction> _seedTransactions() {
    final out = <Transaction>[];
    var n = 0;
    for (var day = 1; day <= 90; day++) {
      // Two or three payments on most days, picked deterministically.
      for (var k = 0; k < (day % 3 == 0 ? 0 : 1); k++) {
        final m = _merchants[(day * 7 + k * 3) % _merchants.length];
        final wobble = 1 + ((day * 13) % 7 - 3) / 20; // ±15%
        out.add(
          Transaction(
            id: 't${n++}',
            at: fakeNow.subtract(Duration(days: day, hours: 2 + day % 9)),
            amountPaise: rupees((m.$4 * wobble).round()),
            merchant: m.$1,
            rawMerchant: m.$1.toUpperCase(),
            category: m.$2,
            methodId: m.$3,
            source: day % 5 == 0 ? TxnSource.clutch : TxnSource.sms,
            last4: _last4(m.$3),
            rewardsPaise: rupees((m.$4 * wobble * 0.015).round()),
            savedPaise: day % 5 == 0 ? rupees(40 + day % 30) : 0,
            methodLabel: _label(m.$3),
          ),
        );
      }
    }
    out.addAll([
      Transaction(
        id: 'netflix-1',
        at: fakeNow.subtract(const Duration(days: 4)),
        amountPaise: rupees(649),
        merchant: 'Netflix',
        category: SpendCategory.entertainment,
        methodId: 'c1',
        source: TxnSource.sms,
        last4: '4321',
      ),
      Transaction(
        id: 'refund-1',
        at: fakeNow.subtract(const Duration(days: 9)),
        amountPaise: rupees(1199),
        merchant: 'Myntra',
        category: SpendCategory.fashion,
        methodId: 'c2',
        direction: TxnDirection.refund,
        source: TxnSource.sms,
        last4: '8810',
      ),
      Transaction(
        id: 'atm-1',
        at: fakeNow.subtract(const Duration(days: 12)),
        amountPaise: rupees(5000),
        merchant: 'Cash withdrawal',
        category: SpendCategory.other,
        methodId: 'b1:debit',
        source: TxnSource.sms,
        mcc: '6011',
      ),
    ]);
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  List<Transaction> recentFakeTransactions(int n) => _txns.take(n).toList();

  int _totalBetween(DateTime from, DateTime to) => _txns
      .where((t) => !t.excluded && !t.at.isBefore(from) && t.at.isBefore(to))
      .fold(0, (a, t) => a + t.signedPaise);

  String? _last4(String methodId) =>
      fakeCards.where((c) => c.id == methodId).firstOrNull?.last4;

  String _label(String methodId) =>
      fakeCards.where((c) => c.id == methodId).firstOrNull?.label ??
      (methodId.startsWith('b1') ? 'HDFC Savings' : methodId);

  bool _matches(Transaction t, TransactionQuery q) {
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

  Stream<List<Transaction>> watchTransactions(TransactionQuery query) =>
      Stream.value([
        for (final t in _txns)
          if (_matches(t, query)) t,
      ]);

  Future<void> addTransaction(Transaction t) async {}
  Future<void> updateTransaction(Transaction t) async {}
  Future<void> splitTransaction(
    String transactionId,
    List<int> partsPaise,
  ) async {}
  Future<void> deleteTransaction(String transactionId) async {}

  Stream<SpendsSummary> watchSpends(DateTime from, DateTime to) {
    final inRange = [
      for (final t in _txns)
        if (!t.excluded && !t.at.isBefore(from) && t.at.isBefore(to)) t,
    ];
    final spends = inRange
        .where((t) => t.direction == TxnDirection.spend)
        .toList();
    final byCategory = <SpendCategory, int>{};
    final byMethod = <String, int>{};
    final byMethodCategory = <String, Map<SpendCategory, int>>{};
    final fixed = <String, (int, int)>{};
    const fixedNames = {'Netflix', 'Spotify', 'Amazon Prime'};
    final byMerchant = <String, (int, int)>{};
    final byMonth = <DateTime, int>{};
    for (final t in spends) {
      byCategory[t.category] = (byCategory[t.category] ?? 0) + t.amountPaise;
      final label = _label(t.methodId);
      byMethod[label] = (byMethod[label] ?? 0) + t.amountPaise;
      final cats = byMethodCategory[label] ??= {};
      cats[t.category] = (cats[t.category] ?? 0) + t.amountPaise;
      if (_fixedChoices[t.merchant] ??
          (fixedNames.contains(t.merchant) ||
              t.category == SpendCategory.rent ||
              t.category == SpendCategory.insurance)) {
        final f = fixed[t.merchant] ?? (0, 0);
        fixed[t.merchant] = (f.$1 + t.amountPaise, f.$2 + 1);
      }
      final m = byMerchant[t.merchant] ?? (0, 0);
      byMerchant[t.merchant] = (m.$1 + t.amountPaise, m.$2 + 1);
      final month = DateTime(t.at.year, t.at.month);
      byMonth[month] = (byMonth[month] ?? 0) + t.amountPaise;
    }
    final sorted = [...spends]
      ..sort((a, b) => b.amountPaise.compareTo(a.amountPaise));
    final refunds = inRange
        .where((t) => t.direction != TxnDirection.spend)
        .fold(0, (a, t) => a + t.amountPaise);
    final spent = spends.fold(0, (a, t) => a + t.amountPaise);
    final total = spent > refunds ? spent - refunds : 0;
    final fixedTotal = fixed.values.fold(0, (a, f) => a + f.$1);
    final byTag = <SpendTag, int>{};
    for (final t in inRange) {
      final tag = _tags[t.id] ?? t.tag;
      byTag[tag] = (byTag[tag] ?? 0) + t.signedPaise;
    }
    return Stream.value(
      SpendsSummary(
        from: from,
        to: to,
        totalPaise: total,
        spentPaise: spent,
        byMethodCategory: byMethodCategory,
        fixedPaise: fixedTotal,
        variablePaise: total - fixedTotal,
        fixedMerchants: [
          for (final e in fixed.entries)
            MerchantTotal(
              merchant: e.key,
              totalPaise: e.value.$1,
              count: e.value.$2,
            ),
        ]..sort((a, b) => b.totalPaise.compareTo(a.totalPaise)),
        byTag: byTag,
        emiMonthlyPaise: _emis
            .where((e) => !e.isOver(fakeNow))
            .fold(0, (a, e) => a + e.instalmentPaise),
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
        subscriptionsYearlyPaise: _subscriptions.fold(
          0,
          (a, s) => a + s.yearlyCostPaise,
        ),
        autopayCount: _autopays.length,
        cashWithdrawalsPaise: spends
            .where((t) => t.mcc == '6011')
            .fold(0, (a, t) => a + t.amountPaise),
        refundsPaise: refunds,
        previousPeriodSpendPaise: _totalBetween(
          from.subtract(to.difference(from)),
          from,
        ),
      ),
    );
  }

  final Map<String, bool> _fixedChoices = {};
  final Map<String, SpendTag> _tags = {};
  final Map<String, bool> _stillUsing = {};

  late final List<Emi> _emis = [
    Emi(
      id: 'e1',
      name: 'Phone',
      instalmentPaise: rupees(5500),
      instalments: 12,
      firstDueOn: DateTime(2026, 8, 5),
      methodId: 'c1',
      pricePaise: rupees(60000),
      feesPaise: rupees(235),
    ),
  ];

  Stream<List<Emi>> watchEmis() => Stream.value([..._emis]);

  Future<void> saveEmi(Emi emi) async => _emis
    ..removeWhere((e) => e.id == emi.id)
    ..add(emi);

  Future<void> removeEmi(String id) async =>
      _emis.removeWhere((e) => e.id == id);

  Future<void> setTransactionTag(String transactionId, SpendTag tag) async =>
      _tags[transactionId] = tag;

  Future<void> setFixedSpend(String merchant, bool? fixed) async =>
      fixed == null
      ? _fixedChoices.remove(merchant)
      : _fixedChoices[merchant] = fixed;

  Future<void> answerSubscription(
    String id, {
    required bool stillUsing,
  }) async => _stillUsing[id] = stillUsing;

  late final List<Subscription> _subscriptions = [
    Subscription(
      id: 's1',
      merchant: 'Netflix',
      amountPaise: rupees(649),
      cadence: Cadence.monthly,
      nextChargeOn: fakeNow.add(const Duration(days: 26)),
      lastChargedOn: fakeNow.subtract(const Duration(days: 4)),
      methodId: 'c1',
      cancelTip: 'Account → Membership → Cancel. Ends at the period end.',
    ),
    Subscription(
      id: 's2',
      merchant: 'Spotify',
      amountPaise: rupees(119),
      cadence: Cadence.monthly,
      nextChargeOn: fakeNow.add(const Duration(days: 9)),
      lastChargedOn: fakeNow.subtract(const Duration(days: 21)),
      methodId: 'c3',
    ),
    Subscription(
      id: 's3',
      merchant: 'Amazon Prime',
      amountPaise: rupees(1499),
      cadence: Cadence.yearly,
      nextChargeOn: fakeNow.add(const Duration(days: 140)),
      lastChargedOn: fakeNow.subtract(const Duration(days: 225)),
      methodId: 'c4',
      category: SpendCategory.other,
    ),
  ];

  late final List<Autopay> _autopays = [
    Autopay(
      id: 'm1',
      payee: 'HDFC Life Insurance',
      methodId: 'b1:upi',
      maxAmountPaise: rupees(2500),
      cadence: Cadence.monthly,
      nextDebitOn: fakeNow.add(const Duration(days: 1)),
      registeredOn: DateTime(2026, 4, 3),
    ),
    Autopay(
      id: 'm2',
      payee: 'Airtel Postpaid',
      methodId: 'c2',
      maxAmountPaise: rupees(999),
      cadence: Cadence.monthly,
      nextDebitOn: fakeNow.add(const Duration(days: 12)),
      registeredOn: DateTime(2025, 11, 20),
    ),
  ];

  Stream<List<Subscription>> watchSubscriptions() => Stream.value([
    for (final s in _subscriptions)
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
        stillUsing: _stillUsing[s.id],
      ),
  ]);

  Stream<List<Autopay>> watchAutopays() => Stream.value(_autopays);

  List<Benefit> _benefits(String cardId) => switch (cardId) {
    'c1' => [
      Benefit(
        id: 'b-c1-lounge',
        cardId: 'c1',
        kind: BenefitKind.lounge,
        title: 'Domestic lounge visits',
        detail: '1 visit a quarter on ₹1 lakh spend in the previous quarter',
        entitlementCount: 2,
        used: 1,
        resetsOn: DateTime(2026, 12, 31),
        claimSoon: true,
        affinity: 0.4,
      ),
      const Benefit(
        id: 'b-c1-fuel',
        cardId: 'c1',
        kind: BenefitKind.fuelWaiver,
        title: '1% fuel surcharge waiver',
        detail: 'On ₹400–₹5,000, up to ₹250 a cycle',
        affinity: 0.7,
      ),
    ],
    'c2' => [
      const Benefit(
        id: 'b-c2-movies',
        cardId: 'c2',
        kind: BenefitKind.movies,
        title: 'BookMyShow vouchers',
        detail: 'Through milestone e-vouchers',
        affinity: 0.2,
      ),
    ],
    'c3' => [
      const Benefit(
        id: 'b-c3-dining',
        cardId: 'c3',
        kind: BenefitKind.dining,
        title: 'Dining discounts',
        detail: 'Up to 15% at partner restaurants',
        affinity: 0.9,
      ),
    ],
    _ => const [],
  };

  Future<void> logBenefitUse(String benefitId) async {}

  Stream<CardDetail> watchCardDetail(String cardId) {
    final card = fakeCards.firstWhere(
      (c) => c.id == cardId,
      orElse: () => fakeCards.first,
    );
    final cycleEnd = DateTime(fakeNow.year, fakeNow.month, card.billingDay);
    final cycleStart = DateTime(
      cycleEnd.year,
      cycleEnd.month - 1,
      card.billingDay + 1,
    );
    final spent = _txns
        .where(
          (t) =>
              t.methodId == cardId &&
              t.direction == TxnDirection.spend &&
              !t.at.isBefore(cycleStart),
        )
        .fold(0, (a, t) => a + t.amountPaise);
    return Stream.value(
      CardDetail(
        card: card,
        pointsExpiryMonths: 24,
        accuracy: card.id == fakeAccuracy.cardId ? fakeAccuracy : null,
        duePaise: rupees(12480),
        nextDueDate: DateTime(fakeNow.year, fakeNow.month + 1, card.dueDay),
        cycleStart: cycleStart,
        cycleEnd: cycleEnd,
        spentThisCyclePaise: spent,
        statements: [
          for (var i = 1; i <= 3; i++)
            Statement(
              cardId: cardId,
              statementDate: DateTime(
                fakeNow.year,
                fakeNow.month - i + 1,
                card.billingDay,
              ),
              dueDate: DateTime(
                fakeNow.year,
                fakeNow.month - i + 2,
                card.dueDay,
              ),
              totalDuePaise: rupees(9000 + i * 1730),
              minDuePaise: rupees(450 + i * 87),
              pointsBalance: card.pointsBalance,
              paidOn: i == 1
                  ? null
                  : DateTime(fakeNow.year, fakeNow.month - i + 2, card.dueDay),
            ),
        ],
        milestones: switch (cardId) {
          'c1' => [fakeMilestone],
          'c4' => [fakeCountMilestone],
          _ => const [],
        },
        caps: [
          CapStatus(
            cardId: cardId,
            label: 'Online partners 5%',
            usedPaise: rupees(620),
            limitPaise: rupees(1000),
            resetsOn: cycleEnd,
          ),
        ],
        estimatedPoints: 8640,
        statementPoints: 8210,
        pointsValuePaise: rupees(2160),
        benefits: _benefits(cardId),
        feeDueOn: DateTime(fakeNow.year + 1, card.anniversaryMonth),
        annualFeePaise: rupees(1000),
        changes: cardId == 'c1' ? fakeChanges : const [],
      ),
    );
  }

  Stream<InsightsFeed> watchInsightsFeed() => Stream.value(
    InsightsFeed(
      changes: fakeChanges,
      offers: [
        for (final o in fakeOffers)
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
            yourSpendPaise: o.merchant == 'Swiggy'
                ? rupees(4620)
                : rupees(7499),
          ),
      ]..sort((a, b) => b.yourSpendPaise.compareTo(a.yourSpendPaise)),
      advice: [
        CardAdvice(
          kind: AdviceKind.moveSpend,
          title: 'Move Amazon spend to ICICI Amazon Pay',
          detail:
              'You spent ₹9,600 at Amazon on Millennia in 90 days. '
              'Amazon Pay earns 5% there with no cap.',
          cardId: 'c4',
          savesPaisePerYear: rupees(1150),
        ),
        const CardAdvice(
          kind: AdviceKind.keep,
          title: 'Keep Axis ACE for groceries and bills',
          detail: 'It is your best card for BigBasket and bill payments.',
          cardId: 'c3',
        ),
      ],
      atRiskPaise: rupees(4850),
    ),
  );

  Stream<DataSourceStatus> watchDataSources() => Stream.value(
    DataSourceStatus(
      sms: SmsAccess.granted,
      lastSmsImportAt: fakeNow.subtract(const Duration(minutes: 14)),
      importedCount: 214,
      unparsedCount: 3,
      statementImports: 2,
      catalogueVersion: '2026.12.02-1',
      gmailConnected: _gmail,
      lastGmailSyncAt: _gmail
          ? fakeNow.subtract(const Duration(minutes: 3))
          : null,
    ),
  );

  bool _gmail = false;

  Future<bool> connectGmail() async => _gmail = true;

  Future<void> disconnectGmail() async => _gmail = false;

  Future<SmsAccess> requestSmsAccess() async => SmsAccess.granted;

  Future<void> openRestrictedSettings() async {}

  Stream<ImportProgress> importSmsHistory({int days = 180}) async* {
    for (var i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      yield ImportProgress(
        scanned: i * 120,
        total: 1200,
        transactions: i * 21,
        cards: i < 4 ? i : 4,
        done: i == 10,
      );
    }
  }

  Future<String> debugReport() async =>
      'Clutch 0.1.1 · Android 14 · catalogue 2026.12.01-1\n'
      'Cards: HDFC Millennia, Axis Ace, RBL Bank Other card (not in Clutch)\n'
      'SMS: granted · 214 read · 3 unparsed\n'
      'Recent errors: none';

  Future<String> unparsedSmsReport() async =>
      'VM-HDFCBK: Rs.XXXX debited from a/c **XXXX on XX-XX-XX to VPA XXXX@XXXX\n'
      'AX-SBICRD: Your Card XXXX statement is ready. Total due Rs.XXXX';

  Future<bool> openStore(String storeName) async => true;

  Future<void> addSubscription(Subscription s) async {}

  Future<void> removeSubscription(String id) async {}

  Future<int> pickAndImportStatement({
    String? cardId,
    String? password,
  }) async => 37;

  Future<String?> pickImage() async => null;

  /// One payment waiting for its SMS, so the "Did you pay?" sheet has data.
  Stream<List<PendingPayment>> watchPendingPayments() => Stream.value([
    if (withPendingPayment)
      PendingPayment(
        id: 'pending-1',
        purchase: Purchase(
          merchant: const Merchant(
            name: 'Swiggy',
            category: SpendCategory.dining,
            confidence: 0.95,
          ),
          amountPaise: rupees(560),
          channel: PayChannel.upiQr,
          at: fakeNow.subtract(const Duration(minutes: 14)),
        ),
        suggestedMethodId: fakeCards.first.id,
        startedAt: fakeNow.subtract(const Duration(minutes: 14)),
      ),
  ]);

  Future<String> startPayment(
    Purchase purchase, {
    required String suggestedMethodId,
  }) async => 'pending-1';

  /// Fires once, a moment after subscribing, like a real SMS match.
  Stream<PaymentConfirmation> watchConfirmations() => Stream.fromFuture(
    Future.delayed(
      const Duration(seconds: 3),
      () => PaymentConfirmation(
        transactionId: 't0',
        merchant: 'Swiggy',
        amountPaise: rupees(560),
        methodLabel: _label(fakeCards.first.id),
        at: fakeNow,
        savedPaise: rupees(28),
      ),
    ),
  );

  Future<void> openUpdate(UpdateInfo update) async {}

  Stream<List<DetectedMethod>> watchDetectedMethods() => Stream.value([
    DetectedMethod(
      id: 'unknown:HDFCBK:5521',
      bank: 'HDFC Bank',
      last4: '5521',
      kind: DetectedKind.card,
      transactionCount: 14,
      spendPaise: rupees(23840),
      billingDay: 12,
      dueDay: 1,
      lastSeen: fakeNow.subtract(const Duration(days: 2)),
      catalogueMatches: const [
        CatalogueCardSummary(
          id: 'hdfc-millennia',
          bank: 'HDFC Bank',
          name: 'Millennia',
          networks: [CardNetwork.visa, CardNetwork.mastercard],
          annualFeePaise: 100000,
        ),
        CatalogueCardSummary(
          id: 'hdfc-regalia-gold',
          bank: 'HDFC Bank',
          name: 'Regalia Gold',
          networks: [CardNetwork.visa, CardNetwork.mastercard],
          annualFeePaise: 250000,
        ),
      ],
    ),
    DetectedMethod(
      id: 'unknown:KOTAKB:0042',
      bank: 'Kotak Mahindra Bank',
      last4: '0042',
      kind: DetectedKind.account,
      transactionCount: 6,
      spendPaise: rupees(4120),
      lastSeen: fakeNow.subtract(const Duration(days: 5)),
    ),
  ]);

  Future<void> dismissDetectedMethod(String id) async {}

  Stream<MissedSavingsReport> watchMissedSavings(DateTime from, DateTime to) {
    final picks = _txns
        .where((t) => !t.at.isBefore(from) && t.at.isBefore(to))
        .where((t) => t.merchant == 'Swiggy' || t.merchant == 'Amazon')
        .take(6)
        .toList();
    final items = [
      for (final t in picks)
        MissedSaving(
          transaction: t,
          usedMethodLabel: _label(t.methodId),
          bestMethodLabel: t.merchant == 'Amazon'
              ? 'Amazon Pay ICICI'
              : 'Swiggy HDFC',
          earnedPaise: t.rewardsPaise,
          bestPaise: t.amountPaise * 5 ~/ 100,
          reason: t.merchant == 'Amazon'
              ? '5% back on Amazon for Prime members'
              : '10% back on Swiggy',
        ),
    ]..sort((a, b) => b.missedPaise.compareTo(a.missedPaise));
    final byBest = <String, int>{};
    for (final i in items) {
      byBest[i.bestMethodLabel] =
          (byBest[i.bestMethodLabel] ?? 0) + i.missedPaise;
    }
    final checked = _txns
        .where((t) => !t.at.isBefore(from) && t.at.isBefore(to))
        .length;
    final earned = items.fold(0, (a, i) => a + i.earnedPaise);
    final missed = items.fold(0, (a, i) => a + i.missedPaise);
    return Stream.value(
      MissedSavingsReport(
        from: from,
        to: to,
        transactionsChecked: checked,
        earnedPaise: rupees(1240) + earned,
        bestPaise: rupees(1240) + earned + missed,
        items: items,
        byBestMethod: byBest,
      ),
    );
  }

  Stream<CheckoutHelperStatus> watchCheckoutHelper() => Stream.value(
    const CheckoutHelperStatus(
      available: true,
      apps: [
        CheckoutApp(
          packageName: 'in.amazon.mShop.android.shopping',
          label: 'Amazon',
          enabled: true,
        ),
        CheckoutApp(
          packageName: 'com.flipkart.android',
          label: 'Flipkart',
          enabled: true,
        ),
        CheckoutApp(
          packageName: 'in.swiggy.android',
          label: 'Swiggy',
          enabled: false,
        ),
        CheckoutApp(
          packageName: 'com.application.zomato',
          label: 'Zomato',
          enabled: false,
        ),
        CheckoutApp(
          packageName: 'com.myntra.android',
          label: 'Myntra',
          enabled: true,
        ),
      ],
    ),
  );

  Future<void> setCheckoutApp(String packageName, bool enabled) async {}

  Future<void> openAccessibilitySettings() async {}

  Future<void> resolvePendingPayment(
    String id, {
    required bool paid,
    String? methodId,
  }) async {}

  String? _pin;
  Future<bool> hasPin() async => _pin != null;
  Future<void> setPin(String? pin) async => _pin = pin;

  Future<int?> pinLength() async => _pin?.length;
  Future<bool> unlockWithPin(String pin) async => pin == _pin;
  Future<Duration?> pinRetryIn() async => null;

  Future<UpdateInfo?> checkForUpdate() async => null;

  /// Two cycles: predicted 412 vs 400 points, then 268 vs 275 (about 2.8% off).
  PointsAccuracy get fakeAccuracy => PointsAccuracy(
    cardId: fakeCards.first.id,
    cycles: [
      AccuracyCycle(
        from: DateTime(
          fakeNow.year,
          fakeNow.month - 2,
          fakeCards.first.billingDay,
        ),
        to: DateTime(
          fakeNow.year,
          fakeNow.month - 1,
          fakeCards.first.billingDay,
        ),
        predictedPoints: 412,
        statementPoints: 400,
      ),
      AccuracyCycle(
        from: DateTime(
          fakeNow.year,
          fakeNow.month - 1,
          fakeCards.first.billingDay,
        ),
        to: DateTime(fakeNow.year, fakeNow.month, fakeCards.first.billingDay),
        predictedPoints: 268,
        statementPoints: 275,
      ),
    ],
  );
}
