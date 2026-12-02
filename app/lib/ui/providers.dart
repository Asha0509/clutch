import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Catalogue version and fetch time, for "Checked …" captions.
final catalogueInfoProvider =
    FutureProvider<({String version, DateTime fetchedAt})>(
      (ref) => ref.watch(clutchRepositoryProvider).catalogueInfo(),
    );
