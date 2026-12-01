import 'models.dart';

/// Everything the UI may ask for. The UI talks to nothing else.
///
/// FakeClutchRepository (this package) powers the UI during design.
/// RealClutchRepository (app/lib/data, Claude Code) powers the shipped app.
abstract interface class ClutchRepository {
  // Home and widget
  Stream<DashboardSummary> watchDashboard();
  Future<WidgetSnapshot> widgetSnapshot();

  // Pay moment
  Future<Merchant> resolveScan(String rawQr);
  Future<List<Merchant>> searchStores(String query);
  Future<Recommendation> recommend(Purchase purchase);
  Future<void> confirmPayment(Purchase purchase, {required String methodId});
  Future<void> setMerchantCategory(Merchant merchant, SpendCategory category);

  /// "Pay in UPI app": opens the user's UPI app with the payee and amount
  /// filled in. Clutch never moves money. False if no UPI app took it; then
  /// show [Merchant.upiId] to copy.
  Future<bool> openPayApp(Merchant merchant, int amountPaise);

  // Cards
  Stream<List<UserCard>> watchCards();
  Future<List<CatalogueCardSummary>> searchCatalogue(String query);
  Future<void> saveCard(UserCard card);
  Future<void> removeCard(String cardId);
  Future<List<MilestoneStatus>> milestones(String cardId);
  Future<List<CapStatus>> caps(String cardId);

  // Bank accounts (UPI from account, debit card, net banking)
  Stream<List<BankAccount>> watchAccounts();
  Future<void> saveAccount(BankAccount account);
  Future<void> removeAccount(String accountId);

  // Alerts and changes
  Stream<List<ClutchAlert>> watchAlerts();

  /// The user handled or closed an alert: it stops showing.
  Future<void> dismissAlert(String alertId);
  Future<BankChange> bankChange(String id);

  // Offers and insights
  Future<List<OfferSummary>> offers({String? query});
  Stream<InsightsSummary> watchInsights(Period period);

  // Settings and pilot
  /// Counts only, for "Share my pilot stats".
  Future<PilotStats> pilotStats();

  /// "Delete everything": cards, accounts, payments and preferences.
  Future<void> deleteAllData();

  // Data freshness, shown in Settings and on every suggestion
  Future<({String version, DateTime fetchedAt})> catalogueInfo();
}
