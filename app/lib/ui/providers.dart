import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// User-selected app theme mode. Defaults to [ThemeMode.light] (warm paper,
/// highest legibility in bright Indian retail/checkout lighting); users can
/// switch to Dark or System in Settings → Appearance.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void set(ThemeMode mode) => state = mode;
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
