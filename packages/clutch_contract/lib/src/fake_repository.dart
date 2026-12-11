import 'dart:async';

import 'catalogue.dart' show CardCondition, MilestonePeriod;
import 'fake_ledger.dart';
import 'feed.dart';
import 'ledger.dart'
    show
        CoachState,
        CoachTip,
        NewCard,
        NewCards,
        PaymentQuestion,
        PaymentQuestionKind,
        PointsAccuracy,
        QuestionChoice,
        RenewalAdvice,
        RenewalVerdict,
        StatementImport,
        StatementProblem;
import 'models.dart';
import 'money.dart';
import 'repository.dart';

/// Illustrative data for designing the UI. NOT real bank terms.
/// Every value here is made up to look realistic.
class FakeClutchRepository with FakeLedger implements ClutchRepository {
  FakeClutchRepository({DateTime? now, this.withPendingPayment = false})
    : _now = now ?? DateTime(2026, 12, 2, 19, 40);

  static final _boot = Stopwatch()..start();

  @override
  Future<Duration?> sinceBoot() async => _boot.elapsed;

  /// Shows one "Did you pay?" item (Swiggy ₹560). Off by default so existing
  /// screens and tests are unchanged; turn on in main_preview.dart.
  @override
  final bool withPendingPayment;

  final DateTime _now;

  @override
  bool get isDemo => true;

  @override
  DateTime get fakeNow => _now;
  @override
  List<UserCard> get fakeCards => _cards;
  @override
  MilestoneStatus get fakeMilestone => _milestone;
  @override
  MilestoneStatus get fakeCountMilestone => _countMilestone;
  @override
  List<BankChange> get fakeChanges => [_bankChange('hdfc-millennia-2027-01')];
  @override
  List<OfferSummary> get fakeOffers => _offers;

  final List<UserCard> _cards = [
    const UserCard(
      id: 'c1',
      catalogueCardId: 'hdfc-millennia',
      bank: 'HDFC',
      name: 'Millennia',
      last4: '4321',
      network: CardNetwork.mastercard,
      billingDay: 10,
      dueDay: 30,
      anniversaryMonth: 3,
    ),
    const UserCard(
      id: 'c2',
      catalogueCardId: 'sbi-simplyclick',
      bank: 'SBI',
      name: 'SimplyCLICK',
      last4: '8810',
      network: CardNetwork.visa,
      billingDay: 18,
      dueDay: 7,
      anniversaryMonth: 1,
      isDefault: true,
    ),
    const UserCard(
      id: 'c3',
      catalogueCardId: 'axis-ace',
      bank: 'Axis',
      name: 'ACE',
      last4: '2207',
      network: CardNetwork.visa,
      billingDay: 3,
      dueDay: 23,
      anniversaryMonth: 8,
    ),
    const UserCard(
      id: 'c4',
      catalogueCardId: 'icici-amazonpay',
      bank: 'ICICI',
      name: 'Amazon Pay',
      last4: '5519',
      network: CardNetwork.visa,
      billingDay: 22,
      dueDay: 10,
      anniversaryMonth: 6,
    ),
  ];

  late final MilestoneStatus _milestone = MilestoneStatus(
    cardId: 'c1',
    cardLabel: 'HDFC Millennia',
    rewardLabel: '₹1,000 voucher',
    spentPaise: rupees(112500),
    thresholdPaise: rupees(150000),
    endsOn: _now.add(const Duration(days: 18)),
    onTrack: true,
  );

  late final List<ClutchAlert> _alerts = [
    ClutchAlert(
      id: 'a1',
      kind: AlertKind.bankChange,
      title: 'HDFC is cutting Millennia rewards',
      body: 'Amazon and Flipkart drop from 5% to 3% on 1 Jan.',
      actionLabel: 'See what it costs you',
      deepLink: '/bank-change/hdfc-millennia-2027-01',
      createdAt: _now,
      impactPaisePerYear: rupees(640),
    ),
    ClutchAlert(
      id: 'a2',
      kind: AlertKind.renewalFee,
      title: 'SBI SimplyCLICK renews in 41 days',
      body: 'Spend ₹18,400 more by 12 Jan to waive the ₹499 fee.',
      actionLabel: 'See options',
      deepLink: '/cards/c2',
      createdAt: _now.subtract(const Duration(hours: 5)),
    ),
    ClutchAlert(
      id: 'a3',
      kind: AlertKind.dueDate,
      title: 'Axis ACE bill due in 3 days',
      body: '₹12,480 due on 5 Dec.',
      actionLabel: 'View card',
      deepLink: '/cards/c3',
      createdAt: _now.subtract(const Duration(hours: 9)),
    ),
  ];

  final List<CategoryPick> _picks = const [
    CategoryPick(
      category: SpendCategory.grocery,
      cardLabel: 'Axis ACE',
      bank: 'Axis',
      rateLabel: '5%',
      switchedRecently: true,
    ),
    CategoryPick(
      category: SpendCategory.dining,
      cardLabel: 'HDFC Millennia',
      bank: 'HDFC',
      rateLabel: '5%',
    ),
    CategoryPick(
      category: SpendCategory.fuel,
      cardLabel: 'SBI SimplyCLICK',
      bank: 'SBI',
      rateLabel: '1% + waiver',
    ),
    CategoryPick(
      category: SpendCategory.electronics,
      cardLabel: 'HDFC Millennia',
      bank: 'HDFC',
      rateLabel: 'Offer',
    ),
  ];

  @override
  Stream<DashboardSummary> watchDashboard() => Stream.value(
    DashboardSummary(
      savedThisMonthPaise: rupees(1240),
      savedThisYearPaise: rupees(8960),
      savedTodayPaise: rupees(125),
      nextMilestone: _milestone,
      todaysBest: _picks,
      topAlerts: _alerts.take(2).toList(),
      recentTransactions: recentFakeTransactions(5),
    ),
  );

  @override
  Future<WidgetSnapshot> widgetSnapshot() async => WidgetSnapshot(
    picks: _picks,
    savedThisMonthPaise: rupees(1240),
    nextMilestone: _milestone,
    nextDueLabel: 'Axis ACE',
    nextDuePaise: rupees(12480),
    topAlertTitle: _alerts.first.title,
    updatedAt: _now,
  );

  @override
  Future<Merchant> resolveScan(String rawQr) async {
    if (rawQr.contains('pn=Ravi')) {
      return const Merchant(
        name: 'Ravi Kumar',
        category: SpendCategory.other,
        upiId: 'ravi.k@okaxis',
        isPerson: true,
      );
    }
    return const Merchant(
      name: 'Croma',
      category: SpendCategory.electronics,
      upiId: 'croma.retail@hdfcbank',
      mcc: '5732',
      confidence: 0.98,
    );
  }

  @override
  Future<List<Merchant>> searchStores(String query) async => const [
    Merchant(name: 'Croma', category: SpendCategory.electronics, mcc: '5732'),
    Merchant(name: 'Amazon', category: SpendCategory.electronics, mcc: '5399'),
    Merchant(name: 'Swiggy', category: SpendCategory.dining, mcc: '5812'),
    Merchant(name: 'BigBasket', category: SpendCategory.grocery, mcc: '5411'),
  ].where((m) => m.name.toLowerCase().contains(query.toLowerCase())).toList();

  @override
  Future<Recommendation> recommend(Purchase purchase) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final amount = purchase.amountPaise;
    final offer = (amount * 5 ~/ 100).clamp(0, rupees(1500));
    final cashback = (amount - offer) ~/ 100;
    final best = PayOption(
      methodId: 'c1',
      kind: MethodKind.creditCard,
      label: 'HDFC Millennia',
      bank: 'HDFC',
      last4: '4321',
      valuePaise: offer + cashback,
      savedVsDefaultPaise: offer + cashback - amount ~/ 100,
      reasonLines: [
        '5% HDFC instant discount at Croma, plus 1% cashback.',
        'Also completes your quarterly milestone.',
      ],
      working: [
        WorkingLine(
          label: 'HDFC instant discount (5%, up to ₹1,500)',
          amountPaise: offer,
        ),
        WorkingLine(
          label: '1% cashback on the amount charged',
          amountPaise: cashback,
        ),
      ],
      offerLabel: '5% instant discount',
      extraDaysToPay: 30,
      completesMilestone: true,
    );
    return Recommendation(
      best: best,
      others: [
        PayOption(
          methodId: 'c2',
          kind: MethodKind.creditCard,
          label: 'SBI SimplyCLICK',
          bank: 'SBI',
          last4: '8810',
          valuePaise: amount ~/ 100,
          savedVsDefaultPaise: 0,
          reasonLines: const ['1 point per ₹100.'],
          whyNot: 'No offer at Croma this week',
        ),
        PayOption(
          methodId: 'c3',
          kind: MethodKind.creditCard,
          label: 'Axis ACE',
          bank: 'Axis',
          last4: '2207',
          valuePaise: 0,
          savedVsDefaultPaise: -(amount ~/ 100),
          reasonLines: const [],
          whyNot: 'Monthly cap used up',
        ),
      ],
      catalogueVersion: '2026.12.02-1',
      checkedAt: _now.subtract(const Duration(hours: 2)),
      sources: [Uri.parse('https://example.com/offer-source')],
    );
  }

  @override
  Future<void> confirmPayment(
    Purchase purchase, {
    required String methodId,
  }) async {}

  @override
  Future<void> setMerchantCategory(
    Merchant merchant,
    SpendCategory category,
  ) async {}

  @override
  Future<bool> openPayAppWithoutAmount(Merchant merchant) async =>
      merchant.upiId != null;

  @override
  Future<bool> openPayApp(Merchant merchant, int amountPaise) async =>
      merchant.upiId != null;

  @override
  Stream<List<UserCard>> watchCards() =>
      Stream.value(List.unmodifiable(_cards));

  @override
  Future<List<CatalogueCardSummary>> debitCardsFor(String bank) async => [
    if (bank.toLowerCase().contains('icici'))
      const CatalogueCardSummary(
        id: 'icici-platinum-debit',
        bank: 'ICICI Bank',
        name: 'Platinum Debit Card',
        networks: [CardNetwork.visa],
        annualFeePaise: 30000,
      ),
  ];

  @override
  Future<List<CatalogueCardSummary>> searchCatalogue(String query) async =>
      const [
            CatalogueCardSummary(
              id: 'hdfc-millennia',
              bank: 'HDFC',
              name: 'Millennia',
              networks: [
                CardNetwork.mastercard,
                CardNetwork.visa,
                CardNetwork.rupay,
              ],
              annualFeePaise: 100000,
            ),
            CatalogueCardSummary(
              id: 'sbi-simplyclick',
              bank: 'SBI',
              name: 'SimplyCLICK',
              networks: [CardNetwork.visa],
              annualFeePaise: 49900,
            ),
            CatalogueCardSummary(
              id: 'axis-ace',
              bank: 'Axis',
              name: 'ACE',
              networks: [CardNetwork.visa],
              annualFeePaise: 49900,
            ),
            CatalogueCardSummary(
              id: 'icici-amazonpay',
              bank: 'ICICI',
              name: 'Amazon Pay',
              networks: [CardNetwork.visa],
              conditions: [_prime],
              asksRenewalMonth: false, // lifetime free
            ),
          ]
          .where(
            (c) => '${c.bank} ${c.name}'.toLowerCase().contains(
              query.toLowerCase(),
            ),
          )
          .toList();

  static const _prime = CardCondition(
    id: 'amazon_prime',
    label: "I'm an Amazon Prime member",
  );

  @override
  Future<List<CardCondition>> cardConditions(String catalogueCardId) async =>
      catalogueCardId == 'icici-amazonpay' ? const [_prime] : const [];

  @override
  Future<void> saveCard(UserCard card) async {}

  @override
  Future<void> removeCard(String cardId) async {}

  @override
  Future<List<MilestoneStatus>> milestones(String cardId) async =>
      switch (cardId) {
        'c1' => [_milestone],
        'c4' => [_countMilestone],
        _ => const [],
      };

  @override
  Future<void> rateSuggestion(
    Purchase purchase, {
    required String suggestedMethodId,
    SuggestionProblem? problem,
  }) async {}

  @override
  Future<List<MilestoneStatus>> closestRewards() async => [
    _countMilestone,
    _milestone,
  ];

  /// Only HDFC Millennia has spend targets here; the other cards return none.
  late final Map<MilestonePeriod, SpendPeriod> _spendPeriods = {
    MilestonePeriod.quarter: SpendPeriod(
      period: MilestonePeriod.quarter,
      startsOn: DateTime(_now.year, (_now.month - 1) ~/ 3 * 3 + 1),
      endsOn: DateTime(_now.year, (_now.month - 1) ~/ 3 * 3 + 4, 0),
      spentPaise: _milestone.spentPaise,
      unlocks: const ['₹1,000 voucher'],
    ),
    MilestonePeriod.feeYear: SpendPeriod(
      period: MilestonePeriod.feeYear,
      startsOn: DateTime(_now.year, 3),
      endsOn: DateTime(_now.year + 1, 3, 0),
      spentPaise: 0,
      unlocks: const ['₹1,000 annual fee waived'],
    ),
  };

  @override
  Future<List<SpendPeriod>> spendPeriods(String cardId) async =>
      cardId == 'c1' ? _spendPeriods.values.toList() : const [];

  final _limits = <String, int>{'c1': rupees(200000)};

  @override
  Future<int?> creditLimit(String cardId) async => _limits[cardId];

  @override
  Future<void> setCreditLimit(String cardId, int? limitPaise) async {
    if (limitPaise != null && limitPaise < 0) {
      throw ArgumentError.value(limitPaise, 'limitPaise', 'negative');
    }
    if (limitPaise == null) {
      _limits.remove(cardId);
    } else {
      _limits[cardId] = limitPaise;
    }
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
    final p = cardId == 'c1' ? _spendPeriods[period] : null;
    if (p == null) return;
    _spendPeriods[period] = SpendPeriod(
      period: period,
      startsOn: p.startsOn,
      endsOn: p.endsOn,
      spentPaise: amountPaise ?? 0,
      unlocks: p.unlocks,
      enteredOn: amountPaise == null ? null : _now,
    );
  }

  /// A payment-count milestone ("4 payments of ₹1,500+ this month").
  late final MilestoneStatus _countMilestone = MilestoneStatus(
    cardId: 'c4',
    cardLabel: 'ICICI Amazon Pay',
    rewardLabel: '1,000 bonus points',
    spentPaise: 0,
    thresholdPaise: 0,
    endsOn: DateTime(_now.year, _now.month + 1, 0),
    onTrack: true,
    paymentsDone: 2,
    paymentsNeeded: 4,
    minPaymentPaise: rupees(1500),
  );

  @override
  Future<List<CapStatus>> caps(String cardId) async => [
    CapStatus(
      cardId: cardId,
      label: 'Online partners 5%',
      usedPaise: rupees(620),
      limitPaise: rupees(1000),
      resetsOn: _now.add(const Duration(days: 8)),
    ),
  ];

  @override
  Stream<List<BankAccount>> watchAccounts() => Stream.value(const [
    BankAccount(id: 'b1', bank: 'HDFC', label: 'HDFC Savings', isDefault: true),
  ]);

  @override
  Future<void> saveAccount(BankAccount account) async {}

  @override
  Future<void> removeAccount(String accountId) async {}

  @override
  Stream<List<ClutchAlert>> watchAlerts() => Stream.value(_alerts);

  @override
  Future<void> dismissAlert(String alertId) async {}

  @override
  Future<BankChange> bankChange(String id) async => _bankChange(id);

  @override
  Future<NewCards> newCards() async => NewCards(
    daysKnown: 90,
    paymentsChecked: 64,
    cards: [
      NewCard(
        catalogueCardId: 'sample-1',
        label: 'Sample Bank Cashback',
        morePaisePerYear: rupees(4250),
        feePaisePerYear: rupees(1180),
        joiningFeePaise: rupees(1180),
        bestFor: const [SpendCategory.dining, SpendCategory.grocery],
        sourceUrl: Uri.parse('https://example.com/card'),
        checkedAt: _now,
      ),
      NewCard(
        catalogueCardId: 'sample-2',
        label: 'Sample Bank Free',
        morePaisePerYear: rupees(1300),
        feePaisePerYear: 0,
        bestFor: const [SpendCategory.electronics],
        sourceUrl: Uri.parse('https://example.com/card2'),
        checkedAt: _now,
      ),
    ],
  );

  @override
  Future<bool> openLink(Uri url) async => true;

  @override
  Future<RenewalAdvice?> renewalAdvice(String cardId) async => RenewalAdvice(
    cardId: cardId,
    verdict: cardId == 'c1' ? RenewalVerdict.reachWaiver : RenewalVerdict.keep,
    renewsOn: DateTime(2027, 1, 1),
    feePaise: rupees(1180),
    extraRewardsPaise: rupees(cardId == 'c1' ? 640 : 2100),
    benefitsUsedPaise: rupees(200),
    leftToWaivePaise: rupees(14500),
    daysKnown: 180,
  );

  List<StatementImport> _batch = const [];

  final _questions = StreamController<List<PaymentQuestion>>.broadcast();
  List<PaymentQuestion> _openQuestions = [
    PaymentQuestion(
      id: 'payee:ravi kumar',
      kind: PaymentQuestionKind.whatIsPayee,
      text: 'What were your 3 payments to RAVI KUMAR (₹2,450)?',
      choices: const [
        QuestionChoice(id: 'cat:grocery', label: 'Groceries'),
        QuestionChoice(id: 'cat:dining', label: 'Food & dining'),
        QuestionChoice(id: 'family', label: 'Family or friend'),
        QuestionChoice(id: 'self', label: 'My own account'),
        QuestionChoice(id: 'cat:other', label: 'Other spending'),
      ],
      transactionIds: const ['t1'],
      at: DateTime(2026, 12, 8),
    ),
    PaymentQuestion(
      id: 'bill:t2',
      kind: PaymentQuestionKind.cardBill,
      text: 'Was ₹20,000 from Kotak 811 on 9 Dec your Axis card bill payment?',
      choices: const [
        QuestionChoice(id: 'yes', label: 'Yes, card bill'),
        QuestionChoice(id: 'no', label: 'No, spending'),
      ],
      transactionIds: const ['t2'],
      at: DateTime(2026, 12, 7),
    ),
  ];

  @override
  Stream<List<PaymentQuestion>> watchPaymentQuestions() async* {
    yield _openQuestions;
    yield* _questions.stream;
  }

  @override
  Future<void> answerPaymentQuestion(String questionId, String choiceId) async {
    _openQuestions = [
      for (final q in _openQuestions)
        if (q.id != questionId) q,
    ];
    _questions.add(_openQuestions);
  }

  @override
  Future<List<StatementImport>> pickStatements() async => _batch = const [
    StatementImport(id: 'p1', number: 1, cardId: 'c1', added: 14),
    StatementImport(id: 'p2', number: 2, problem: StatementProblem.password),
    StatementImport(id: 'p3', number: 3, problem: StatementProblem.whichCard),
    StatementImport(id: 'p4', number: 4, problem: StatementProblem.unreadable),
  ];

  @override
  Future<List<StatementImport>> findMailStatements() => pickStatements();

  bool _smallNoticeHidden = false;

  @override
  Future<String?> smallPaymentsNotice() async => _smallNoticeHidden
      ? null
      : 'From 1 January banks may stop SMS for payments of ₹500 and below. '
            'Connect Gmail so Clutch still sees them.';

  @override
  Future<void> dismissSmallPaymentsNotice() async => _smallNoticeHidden = true;

  final _coachOff = <String>{};

  @override
  Future<CoachState> coachTips() async => CoachState(
    monthsLearned: 3,
    categorisedPercent: 91,
    tips: [
      if (!_coachOff.contains('dining'))
        const CoachTip(
          id: 'coach-dining-2026-11',
          category: SpendCategory.dining,
          usualPaise: 420000,
          recentPaise: 640000,
          cutPerMonthPaise: 220000,
          monthsAbove: 2,
        ),
      if (!_coachOff.contains('fashion'))
        const CoachTip(
          id: 'coach-fashion-2026-11',
          category: SpendCategory.fashion,
          usualPaise: 150000,
          recentPaise: 310000,
          cutPerMonthPaise: 160000,
          monthsAbove: 1,
        ),
    ],
  );

  @override
  Future<void> answerCoachTip(String id, {required bool useful}) async {
    if (!useful) _coachOff.add(id.split('-')[1]);
  }

  @override
  Future<List<StatementImport>> answerStatement(
    String id, {
    String? cardId,
    String? password,
  }) async => _batch = [
    for (final s in _batch)
      s.id == id && (cardId ?? password ?? '').isNotEmpty
          ? StatementImport(
              id: s.id,
              number: s.number,
              cardId: cardId ?? 'c2',
              added: 9,
            )
          : s,
  ];

  @override
  Future<List<StatementImport>> answerStatementAccount(
    String id,
    String accountId,
  ) async => _batch = [
    for (final s in _batch)
      s.id == id
          ? StatementImport(
              id: s.id,
              number: s.number,
              accountId: accountId,
              added: 9,
            )
          : s,
  ];

  @override
  Future<void> closeStatements() async => _batch = const [];

  ClutchAccount? _account;
  final _accounts = StreamController<ClutchAccount?>.broadcast();

  void _setAccount(ClutchAccount? a) => _accounts.add(_account = a);

  @override
  Future<bool> accountsAvailable() async => true;

  @override
  Stream<ClutchAccount?> watchAccount() async* {
    yield _account;
    yield* _accounts.stream;
  }

  @override
  Future<void> signIn(String email, {required bool shareUsage}) async {
    if (!email.contains('@')) {
      throw ArgumentError('Enter a valid email address');
    }
    _setAccount(ClutchAccount(email: email.trim(), sharesUsage: shareUsage));
  }

  @override
  Future<void> signOut() async => _setAccount(null);

  @override
  Future<void> deleteAccount() async => _setAccount(null);

  @override
  Future<void> setUsageSharing(bool on) async => _account == null
      ? null
      : _setAccount(ClutchAccount(email: _account!.email, sharesUsage: on));

  @override
  Future<List<String>> usageWaiting() async => const [
    '{"kind":"screen","name":"/cards","count":1,"at":"2026-12-02T14:10:00Z"}',
  ];

  FeedPrefs _feedPrefs = const FeedPrefs();
  final Set<String> _hiddenFeed = {};

  late final List<FeedItem> _feed = [
    FeedItem(
      id: 'u1',
      bank: 'HDFC Bank',
      title: 'Millennia cashback drops from 5% to 3%',
      summary: 'Amazon and Flipkart earn 3% instead of 5%.',
      topic: FeedTopic.rewards,
      relevance: FeedRelevance.affectsYou,
      why:
          'From your last 90 days: about ₹2,670 a month on the spend this affects.',
      cardIds: const ['c1'],
      cardLabels: const ['HDFC Millennia'],
      publishedOn: _now.subtract(const Duration(days: 2)),
      effectiveOn: DateTime(2027, 1, 1),
      before: '5%',
      after: '3%',
      sourceUrl: Uri.parse('https://example.com/bank-notice'),
      impactPaisePerYear: rupees(640),
      change: _bankChange('u1'),
    ),
    FeedItem(
      id: 'u2',
      bank: 'ICICI Bank',
      title: 'Replacement card fee goes up',
      summary: 'A replacement card costs ₹300 plus GST instead of ₹200.',
      topic: FeedTopic.fees,
      relevance: FeedRelevance.yourCard,
      why: 'You hold ICICI Amazon Pay.',
      cardIds: const ['c4'],
      cardLabels: const ['ICICI Amazon Pay'],
      publishedOn: _now.subtract(const Duration(days: 5)),
      before: '₹200 + GST',
      after: '₹300 + GST',
      sourceUrl: Uri.parse('https://example.com/icici-notice'),
    ),
    FeedItem(
      id: 'u3',
      title: 'New rule for UPI payments',
      summary: 'An example of a rule that applies to every UPI user.',
      topic: FeedTopic.upiRbi,
      relevance: FeedRelevance.everyone,
      why: 'Applies to everyone.',
      publishedOn: _now.subtract(const Duration(days: 1)),
      sourceUrl: Uri.parse('https://example.com/upi-rule'),
    ),
    FeedItem(
      id: 'u4',
      bank: 'Axis Bank',
      title: 'Lounge visits now need a minimum spend',
      summary: 'An example of an update about a card you do not hold.',
      topic: FeedTopic.lounge,
      relevance: FeedRelevance.notYourCard,
      why: 'Not one of your cards.',
      publishedOn: _now,
      sourceUrl: Uri.parse('https://example.com/axis-notice'),
    ),
  ];

  @override
  Stream<BankFeed> watchBankFeed() {
    final visible = [
      for (final x in _feed)
        if (!_hiddenFeed.contains(x.id)) x,
    ];
    return Stream.value(
      BankFeed(
        forYou: [
          for (final x in visible)
            if (x.costsMoney ||
                (!_feedPrefs.hiddenTopics.contains(x.topic) &&
                    (x.bank == null ||
                        _feedPrefs.banks.isEmpty ||
                        _feedPrefs.banks.contains(x.bank))))
              x,
        ],
        latest: [...visible]
          ..sort((a, b) => b.publishedOn.compareTo(a.publishedOn)),
      ),
    );
  }

  @override
  Future<FeedPrefs> feedPrefs() async => _feedPrefs;

  @override
  Future<void> setFeedPrefs(FeedPrefs prefs) async => _feedPrefs = prefs;

  @override
  Future<List<String>> feedBanks() async => const [
    'Axis Bank',
    'HDFC Bank',
    'ICICI Bank',
  ];

  @override
  Future<void> hideFeedItem(String id, {bool hidden = true}) async =>
      hidden ? _hiddenFeed.add(id) : _hiddenFeed.remove(id);

  @override
  Future<void> feedItemOpened(FeedItem item) async {}

  BankChange _bankChange(String id) => BankChange(
    id: id,
    cardLabel: 'HDFC Millennia',
    headline: "Millennia's cashback on Amazon and Flipkart drops from 5% to 3%",
    effectiveOn: DateTime(2027, 1, 1),
    impactPaisePerYear: rupees(640),
    basis: 'From your last 90 days: about ₹2,670 a month on these two stores.',
    diffs: const [
      RuleDiff(label: 'Amazon, Flipkart', before: '5%', after: '3%'),
      RuleDiff(label: 'Monthly cap', before: '₹1,000', after: '₹1,000'),
    ],
    actions: [
      ChangeAction(
        title: 'Move Amazon spend to ICICI Amazon Pay',
        caption: 'A card you already hold',
        savesPaisePerYear: rupees(560),
        recommended: true,
      ),
      const ChangeAction(
        title: 'Keep Millennia for dining',
        caption: 'Still your best dining card',
      ),
    ],
    sourceUrl: Uri.parse('https://example.com/bank-notice'),
    verifiedAt: _now,
  );

  @override
  Future<List<OfferSummary>> offers({String? query}) async {
    final q = query?.trim().toLowerCase();
    return [
      for (final o in _offers)
        if (q == null ||
            q.isEmpty ||
            o.merchant.toLowerCase().contains(q) ||
            o.bank.toLowerCase().contains(q))
          o,
    ];
  }

  late final List<OfferSummary> _offers = [
    OfferSummary(
      id: 'o1',
      merchant: 'Croma',
      bank: 'HDFC',
      headline: '5% instant discount, up to ₹1,500',
      validTo: DateTime(2026, 12, 31),
      eligibleCardLabels: const ['HDFC Millennia'],
      minSpendPaise: rupees(15000),
      maxDiscountPaise: rupees(1500),
      sourceUrl: Uri.parse('https://example.com/offer'),
      checkedAt: _now,
    ),
    OfferSummary(
      id: 'o2',
      merchant: 'Swiggy',
      bank: 'Axis',
      headline: '₹120 off on orders above ₹500',
      validTo: DateTime(2026, 12, 15),
      eligibleCardLabels: const ['Axis ACE'],
      minSpendPaise: rupees(500),
      sourceUrl: Uri.parse('https://example.com/offer2'),
      checkedAt: _now,
    ),
  ];

  @override
  Stream<InsightsSummary> watchInsights(Period period) => Stream.value(
    InsightsSummary(
      period: period,
      spendPaise: rupees(64250),
      rewardsPaise: rupees(1890),
      savedPaise: rupees(1240),
      missedPaise: rupees(310),
      atRiskPaise: rupees(4850),
      extraDaysToPay: 46,
      byCategory: {
        SpendCategory.grocery: rupees(14200),
        SpendCategory.dining: rupees(9800),
        SpendCategory.electronics: rupees(24999),
        SpendCategory.fuel: rupees(6300),
        SpendCategory.other: rupees(8951),
      },
      byCard: {
        'HDFC Millennia': rupees(34800),
        'Axis ACE': rupees(16100),
        'SBI SimplyCLICK': rupees(13350),
      },
    ),
  );

  @override
  Future<List<PointsAccuracy>> pointsAccuracy() async => [fakeAccuracy];

  @override
  Future<PilotStats> pilotStats() async => PilotStats(
    checksLast7Days: 9,
    suggestionsShown: 41,
    paymentsConfirmed: 23,
    suggestionsFollowed: 19,
    cards: _cards.length,
    daysActive: 17,
    firstUsedOn: _now.subtract(const Duration(days: 24)),
  );

  @override
  Future<void> deleteAllData() async {}

  bool _locked = false;

  @override
  Future<bool> appLockEnabled() async => _locked;

  @override
  Future<bool> setAppLock(bool enabled) async => _locked = enabled;

  @override
  Future<bool> unlock() async => true;

  @override
  Future<String> exportBackup(String passphrase) async =>
      'clutch-backup-1:FAKEFAKEFAKE';

  @override
  Future<void> importBackup(String backup, String passphrase) async {
    if (!backup.startsWith('clutch-backup-1:')) {
      throw const FormatException('Not a Clutch backup');
    }
  }

  @override
  Future<({String version, DateTime fetchedAt})> catalogueInfo() async => (
    version: '2026.12.02-1',
    fetchedAt: _now.subtract(const Duration(hours: 2)),
  );

  @override
  Future<String?> appVersion() async => '0.1.5';

  @override
  Future<bool> isLiteBuild() async => false;

  AppThemeMode _themeMode = AppThemeMode.light;

  @override
  Future<AppThemeMode> themeMode() async => _themeMode;

  @override
  Future<void> setThemeMode(AppThemeMode mode) async => _themeMode = mode;

  bool _screenshots = false;

  @override
  Future<bool> screenshotsAllowed() async => _screenshots;

  @override
  Future<void> setScreenshotsAllowed(bool allowed) async =>
      _screenshots = allowed;

  /// Handy for previews: format with the shared helper.
  static String money(int paise) => formatRupees(paise);
}
