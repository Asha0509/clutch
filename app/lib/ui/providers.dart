import 'dart:async';

import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// User-selected app theme mode. Defaults to [ThemeMode.light] (warm paper,
/// highest legibility in bright Indian retail/checkout lighting); reads and
/// persists the Settings → Appearance choice through [ClutchRepository].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  int _generation = 0;

  @override
  ThemeMode build() {
    final repo = ref.watch(clutchRepositoryProvider);
    final gen = ++_generation;
    var disposed = false;
    ref.onDispose(() => disposed = true);
    unawaited(_load(repo, gen, () => disposed));
    return ThemeMode.light;
  }

  Future<void> _load(
    ClutchRepository repo,
    int gen,
    bool Function() isDisposed,
  ) async {
    try {
      final saved = await repo.themeMode();
      if (isDisposed() || _generation != gen) return;
      state = ThemeMode.values.byName(saved.name);
    } catch (_) {
      // Fall back to default light theme if loading fails.
    }
  }

  Future<void> set(ThemeMode mode) async {
    _generation++;
    state = mode;
    final repo = ref.read(clutchRepositoryProvider);
    await repo.setThemeMode(AppThemeMode.values.byName(mode.name));
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// The repository the UI reads from.
///
/// Defaults to [FakeClutchRepository] for previews and tests. The real app
/// overrides this in `main.dart` with `RealClutchRepository`.
final clutchRepositoryProvider = Provider<ClutchRepository>(
  (ref) => FakeClutchRepository(),
);

/// "Now", injectable so previews and goldens show stable relative times
/// ("Checked 2h ago") against the fake data's clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Home dashboard summary stream.
final dashboardProvider = StreamProvider<DashboardSummary>(
  (ref) => ref.watch(clutchRepositoryProvider).watchDashboard(),
);

/// The user's cards, for labels such as "your default card".
final cardsProvider = StreamProvider<List<UserCard>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchCards(),
);

/// The user's bank accounts (UPI from account, debit card, net banking).
final accountsProvider = StreamProvider<List<BankAccount>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchAccounts(),
);

/// Active alerts stream.
final alertsProvider = StreamProvider<List<ClutchAlert>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchAlerts(),
);

/// Insights summary stream by period.
final insightsProvider = StreamProvider.family<InsightsSummary, Period>(
  (ref, period) => ref.watch(clutchRepositoryProvider).watchInsights(period),
);

/// Active bank tie-ups and merchant offers for the user's cards.
final offersProvider = FutureProvider<List<OfferSummary>>(
  (ref) => ref.watch(clutchRepositoryProvider).offers(),
);

/// Insights feed (policy changes, offers ranked by your spend, advice, at-risk).
final insightsFeedProvider = StreamProvider<InsightsFeed>(
  (ref) => ref.watch(clutchRepositoryProvider).watchInsightsFeed(),
);

/// Per-card full detail (cycle, statements, points, milestones, caps, benefits).
final cardDetailProvider = StreamProvider.family<CardDetail, String>(
  (ref, cardId) => ref.watch(clutchRepositoryProvider).watchCardDetail(cardId),
);

/// Membership/tier conditions for a catalogue card (e.g. Amazon Prime).
final cardConditionsProvider =
    FutureProvider.family<List<CardCondition>, String>(
      (ref, catalogueCardId) =>
          ref.watch(clutchRepositoryProvider).cardConditions(catalogueCardId),
    );

/// Spends dashboard summary for a date range.
final spendsProvider =
    StreamProvider.family<SpendsSummary, ({DateTime from, DateTime to})>(
      (ref, range) =>
          ref.watch(clutchRepositoryProvider).watchSpends(range.from, range.to),
    );

/// Recurring subscriptions detected from transactions.
final subscriptionsProvider = StreamProvider<List<Subscription>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchSubscriptions(),
);

/// E-mandates / autopays detected from bank SMS.
final autopaysProvider = StreamProvider<List<Autopay>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchAutopays(),
);

/// Recent transactions (unfiltered) for Home and quick views.
final recentTransactionsProvider = StreamProvider<List<Transaction>>(
  (ref) => ref
      .watch(clutchRepositoryProvider)
      .watchTransactions(const TransactionQuery()),
);

/// Data source status (SMS permission, import counts, statements).
final dataSourcesProvider = StreamProvider<DataSourceStatus>(
  (ref) => ref.watch(clutchRepositoryProvider).watchDataSources(),
);

/// Unmatched Clutch-initiated payments ("Did you pay?").
final pendingPaymentsProvider = StreamProvider<List<PendingPayment>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchPendingPayments(),
);

/// Available APK update from the release feed, if any.
final updateInfoProvider = FutureProvider<UpdateInfo?>(
  (ref) => ref.watch(clutchRepositoryProvider).checkForUpdate(),
);

/// SMS-confirmed payments while the app is running ("Paid with X · +₹Y saved").
final confirmationsProvider = StreamProvider<PaymentConfirmation>(
  (ref) => ref.watch(clutchRepositoryProvider).watchConfirmations(),
);

/// Cards and accounts seen in bank SMS that aren't in the wallet yet.
final detectedMethodsProvider = StreamProvider<List<DetectedMethod>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchDetectedMethods(),
);

/// "Money left on the table" report for a date range.
final missedSavingsProvider =
    StreamProvider.family<MissedSavingsReport, ({DateTime from, DateTime to})>(
      (ref, range) => ref
          .watch(clutchRepositoryProvider)
          .watchMissedSavings(range.from, range.to),
    );

/// Opt-in Accessibility checkout helper status.
final checkoutHelperProvider = StreamProvider<CheckoutHelperStatus>(
  (ref) => ref.watch(clutchRepositoryProvider).watchCheckoutHelper(),
);

/// Catalogue version and fetch time, for "Checked …" captions.
final catalogueInfoProvider =
    FutureProvider<({String version, DateTime fetchedAt})>(
      (ref) => ref.watch(clutchRepositoryProvider).catalogueInfo(),
    );

/// Installed app version string (e.g. "0.1.5"), for Settings → About.
final appVersionProvider = FutureProvider<String?>(
  (ref) => ref.watch(clutchRepositoryProvider).appVersion(),
);

/// True in the "lite" APK (built without SMS or Accessibility for Play Protect).
final isLiteBuildProvider = FutureProvider<bool>(
  (ref) => ref.watch(clutchRepositoryProvider).isLiteBuild(),
);

/// Predicted vs statement points accuracy per points card.
final pointsAccuracyProvider = FutureProvider<List<PointsAccuracy>>(
  (ref) => ref.watch(clutchRepositoryProvider).pointsAccuracy(),
);

/// Spend periods with milestones/fee waivers for a card, for "Spent so far".
final spendPeriodsProvider = FutureProvider.family<List<SpendPeriod>, String>(
  (ref, cardId) => ref.watch(clutchRepositoryProvider).spendPeriods(cardId),
);

/// Milestones and fee waivers already started on any card, sorted by least more
/// spend first. Refreshes when Home dashboard data updates.
final closestRewardsProvider = FutureProvider<List<MilestoneStatus>>((ref) {
  ref.watch(dashboardProvider);
  return ref.watch(clutchRepositoryProvider).closestRewards();
});

/// Bank, RBI and UPI updates feed ("For you" and "Latest").
final bankFeedProvider = StreamProvider<BankFeed>(
  (ref) => ref.watch(clutchRepositoryProvider).watchBankFeed(),
);

/// User's bank updates feed preferences.
final feedPrefsProvider = FutureProvider<FeedPrefs>(
  (ref) => ref.watch(clutchRepositoryProvider).feedPrefs(),
);

/// Banks available to filter/pick in the bank updates feed.
final feedBanksProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(clutchRepositoryProvider).feedBanks(),
);

/// Running and finished EMIs, next due first.
final emisProvider = StreamProvider<List<Emi>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchEmis(),
);

/// Questions about doubtful payments (card bill, refund, payee).
final paymentQuestionsProvider = StreamProvider<List<PaymentQuestion>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchPaymentQuestions(),
);

/// "Small payments may be missing" notice asking to connect Gmail, or null.
final smallPaymentsNoticeProvider = FutureProvider<String?>(
  (ref) => ref.watch(clutchRepositoryProvider).smallPaymentsNotice(),
);

/// Savings coach tips (or learning progress while locked).
final coachTipsProvider = FutureProvider<CoachState>(
  (ref) => ref.watch(clutchRepositoryProvider).coachTips(),
);
