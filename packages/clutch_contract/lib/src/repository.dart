import 'catalogue.dart' show CardCondition, MilestonePeriod;
import 'feed.dart';
import 'ledger.dart';
import 'models.dart';

/// Everything the UI may ask for. The UI talks to nothing else.
///
/// FakeClutchRepository (this package) powers the UI during design.
/// RealClutchRepository (app/lib/data, Claude Code) powers the shipped app.
abstract interface class ClutchRepository {
  /// Sample data, nothing saved (the demo build and UI previews). The UI shows
  /// a "Demo" banner and may offer sample payees only when this is true.
  bool get isDemo;

  // Home and widget
  Stream<DashboardSummary> watchDashboard();
  Future<WidgetSnapshot> widgetSnapshot();

  // Pay moment
  Future<Merchant> resolveScan(String rawQr);
  Future<List<Merchant>> searchStores(String query);

  /// "Open Amazon" after the suggestion (SPEC §4.2): opens the store's app
  /// (or site). False for stores Clutch has no link for: hide the button.
  Future<bool> openStore(String storeName);
  Future<Recommendation> recommend(Purchase purchase);
  Future<void> confirmPayment(Purchase purchase, {required String methodId});
  Future<void> setMerchantCategory(Merchant merchant, SpendCategory category);

  /// "Pay in UPI app": opens the user's UPI app with the payee and amount
  /// filled in. Clutch never moves money. False if no UPI app took it; then
  /// show [Merchant.upiId] to copy.
  Future<bool> openPayApp(Merchant merchant, int amountPaise);

  /// For "The UPI app refused it?": opens the UPI app with the payee only, and
  /// the user types the amount there. False if no UPI app took it.
  Future<bool> openPayAppWithoutAmount(Merchant merchant);

  // Cards
  Stream<List<UserCard>> watchCards();

  /// Credit cards only.
  Future<List<CatalogueCardSummary>> searchCatalogue(String query);

  /// Holder conditions for a catalogue card, for the edit-card switches.
  Future<List<CardCondition>> cardConditions(String catalogueCardId);

  /// The bank's debit cards in the catalogue, for the add-account sheet
  /// (sets [BankAccount.debitCatalogueId]). Empty when none are listed.
  Future<List<CatalogueCardSummary>> debitCardsFor(String bank);
  Future<void> saveCard(UserCard card);
  Future<void> removeCard(String cardId);
  Future<List<MilestoneStatus>> milestones(String cardId);

  /// "Closest to a reward": milestones and fee waivers already started on any
  /// card, the one needing the least more spend first. Reached ones are left out.
  Future<List<MilestoneStatus>> closestRewards();

  /// Periods to ask "how much have you spent so far?" about. Empty when the
  /// card has no spend milestone or fee waiver (don't ask then).
  Future<List<SpendPeriod>> spendPeriods(String cardId);

  /// The user's total for the current [period], from their bank app. Replaces
  /// Clutch's own total up to now; later payments add to it. Null clears it.
  /// Throws [ArgumentError] on a negative amount or an unknown card.
  Future<void> setSpentSoFar(
    String cardId,
    MilestonePeriod period,
    int? amountPaise,
  );
  Future<List<CapStatus>> caps(String cardId);

  /// The card's total credit limit: typed by the user or read from its
  /// statement. Null = not known. Used for the "limit in use" alert.
  Future<int?> creditLimit(String cardId);

  /// Null clears it. Throws [ArgumentError] on a negative amount.
  Future<void> setCreditLimit(String cardId, int? limitPaise);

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

  // Privacy
  Future<bool> appLockEnabled();

  /// Turning the lock on asks the user to unlock once first. Returns the
  /// lock's state afterwards.
  Future<bool> setAppLock(bool enabled);

  /// Fingerprint, face or the phone's screen lock. True if the user got in.
  Future<bool> unlock();

  /// Everything the user entered, encrypted with [passphrase], as text to
  /// copy and keep (no files: the UI has no file plugin).
  Future<String> exportBackup(String passphrase);

  /// Replaces this phone's data with a backup. Throws [FormatException] on a
  /// wrong passphrase or a damaged backup, and then changes nothing.
  Future<void> importBackup(String backup, String passphrase);

  // Account and usage (SPEC §1.4)
  /// False in builds without a server: then hide everything about login.
  Future<bool> accountsAvailable();

  /// Null when signed out.
  Stream<ClutchAccount?> watchAccount();

  /// Works offline. Throws [ArgumentError] on a bad email, and [StateError] when
  /// an earlier account is still being deleted and there is no internet.
  Future<void> signIn(String email, {required bool shareUsage});
  Future<void> signOut();
  Future<void> setUsageSharing(bool on);

  /// Deletes the login and everything sent. The data on the phone stays.
  Future<void> deleteAccount();

  /// The exact lines waiting to be sent, for "See what is sent".
  Future<List<String>> usageWaiting();

  // Settings and pilot
  /// Counts only, for "Share my pilot stats".
  Future<PilotStats> pilotStats();

  /// Predicted vs statement points for every card with comparable statements
  /// ("Clutch was within 3.2% of your statements").
  Future<List<PointsAccuracy>> pointsAccuracy();

  /// "Delete everything": cards, accounts, payments and preferences.
  Future<void> deleteAllData();

  // Transactions (SPEC §5)
  Stream<List<Transaction>> watchTransactions(TransactionQuery query);
  Future<void> addTransaction(Transaction t);

  /// Edits category, note, excluded, method. A category edit also teaches
  /// the categoriser for that merchant.
  Future<void> updateTransaction(Transaction t);

  /// Replaces [transactionId] with parts whose amounts add up to it.
  Future<void> splitTransaction(String transactionId, List<int> partsPaise);
  Future<void> deleteTransaction(String transactionId);

  // Spends, subscriptions, autopays
  Stream<SpendsSummary> watchSpends(DateTime from, DateTime to);
  Stream<List<Subscription>> watchSubscriptions();

  /// A subscription entered by hand (SPEC §3.3), shown with the detected ones.
  Future<void> addSubscription(Subscription s);

  /// Removes a manual subscription, or hides a detected one that isn't one.
  Future<void> removeSubscription(String id);
  Stream<List<Autopay>> watchAutopays();

  /// "Still using it?" Clutch can't see use inside other apps, so it asks when
  /// [Subscription.stillUsing] is null.
  Future<void> answerSubscription(String id, {required bool stillUsing});

  /// Running and finished EMIs, next due first.
  Stream<List<Emi>> watchEmis();

  /// Adds or replaces one. Throws [ArgumentError] on amounts or counts below 1.
  Future<void> saveEmi(Emi emi);
  Future<void> removeEmi(String id);

  Future<void> setTransactionTag(String transactionId, SpendTag tag);

  /// "Count [merchant] as fixed / variable"; null goes back to Clutch's own rule.
  Future<void> setFixedSpend(String merchant, bool? fixed);

  // Card detail and benefits
  Stream<CardDetail> watchCardDetail(String cardId);
  Future<void> logBenefitUse(String benefitId);

  // Insights: policy changes, offers ranked by your spend, advice
  Stream<InsightsFeed> watchInsightsFeed();

  /// New cards worth getting for this person's own spending, after fees. Clutch
  /// earns no commission on them. Takes a moment: load it when opened.
  Future<NewCards> newCards();

  /// Opens a bank's page in the browser. False if it can't: then offer to copy it.
  Future<bool> openLink(Uri url);

  /// Worth its next fee? Null when Clutch doesn't know the card's fee.
  Future<RenewalAdvice?> renewalAdvice(String cardId);

  // Bank updates feed (SPEC §1.2)
  /// "For you" (filtered and ranked on the phone) and "Latest" (everything).
  Stream<BankFeed> watchBankFeed();
  Future<FeedPrefs> feedPrefs();
  Future<void> setFeedPrefs(FeedPrefs prefs);

  /// Banks to offer in the feed's settings.
  Future<List<String>> feedBanks();

  /// "Don't show this": removes one item from both lists; undo with [hidden] false.
  Future<void> hideFeedItem(String id, {bool hidden = true});

  /// Call when the user opens an item: topics they read move up.
  Future<void> feedItemOpened(FeedItem item);

  // Data sources (SMS, statements)
  Stream<DataSourceStatus> watchDataSources();

  /// Asks for SMS permission. [SmsAccess.restricted] means the user must
  /// first allow restricted settings in App info (sideloaded APK).
  Future<SmsAccess> requestSmsAccess();

  /// Opens App info so the user can allow restricted settings.
  Future<void> openRestrictedSettings();
  Stream<ImportProgress> importSmsHistory({int days = 180});

  /// Shows Google's screen, then reads the last 180 days of bank email on
  /// the phone. False if the user said no, or Google refused: until Google
  /// approves Clutch, only people added as test users get in.
  Future<bool> connectGmail();

  /// Stops reading Gmail and takes Google's permission back. Payments
  /// already read stay.
  Future<void> disconnectGmail();

  /// Unparsed bank SMS with digits masked, for the user to share.
  Future<String> unparsedSmsReport();

  /// A redacted report to share when something goes wrong: app and Android
  /// version, catalogue version, card products (no numbers), cards the
  /// catalogue lacks, SMS status and recent errors. No amounts, no last 4.
  Future<String> debugReport();

  /// "Was this right?" about the method Clutch suggested for [purchase]:
  /// [problem] null means yes. Kept on the phone and added to [debugReport]
  /// without the amount, the payee or any card number.
  Future<void> rateSuggestion(
    Purchase purchase, {
    required String suggestedMethodId,
    SuggestionProblem? problem,
  });

  /// Opens the system file picker for a statement PDF. Returns the number of
  /// transactions added; throws [FormatException] on a wrong password.
  Future<int> pickAndImportStatement({String? cardId, String? password});

  /// Picks several statement PDFs at once (24 at most) and reads each into its
  /// own card. Saved passwords are tried first. Never throws: files that need an
  /// answer come back with a [StatementProblem]. Empty when nothing was picked.
  Future<List<StatementImport>> pickStatements();

  /// Like [pickStatements], with the statement PDFs Clutch finds in the
  /// user's Gmail (bank mail of the last 12 months, newest 24). Same answers
  /// and [closeStatements] after. Empty when Gmail isn't connected or has none.
  Future<List<StatementImport>> findMailStatements();

  /// "Small payments may be missing" (no bank SMS for ₹500 and below from
  /// January 2027): one line asking to connect Gmail, or null when Gmail is
  /// connected, the user dismissed it, or there are no cards yet.
  Future<String?> smallPaymentsNotice();

  /// Hides [smallPaymentsNotice] for good.
  Future<void> dismissSmallPaymentsNotice();

  /// Savings coach (SPEC §1.6): up to 2 tips on categories above the
  /// person's own usual, or how far learning has got ("2 of 3 months").
  Future<CoachState> coachTips();

  /// "Was this useful?" on a [CoachTip]. Not useful: no more tips for that
  /// category.
  Future<void> answerCoachTip(String id, {required bool useful});

  /// Payments Clutch wasn't sure about, newest first. The answer is
  /// remembered (per payee for `whatIsPayee`), so each is asked once.
  Stream<List<PaymentQuestion>> watchPaymentQuestions();

  /// [choiceId] is one of the question's `choices`.
  Future<void> answerPaymentQuestion(String questionId, String choiceId);

  /// Answers one file's problem. Returns the whole batch again: a new password
  /// also opens the other files it fits.
  Future<List<StatementImport>> answerStatement(
    String id, {
    String? cardId,
    String? password,
  });

  /// Answers "which one is it for?" with a bank account: for a bank account
  /// statement (from another app, or when no account's last 4 matched).
  Future<List<StatementImport>> answerStatementAccount(
    String id,
    String accountId,
  );

  /// Call when the user leaves: deletes the files still waiting.
  Future<void> closeStatements();

  /// Scan from gallery: opens the system image picker, returns a local file
  /// path for the scanner to read (e.g. `MobileScannerController.analyzeImage`),
  /// or null if the user cancelled.
  Future<String?> pickImage();

  // Payment confirmation ("Did you pay?")
  /// Call when the user taps Pay (or "I'll tap my card"), before
  /// [openPayApp]. The bank SMS then confirms it; unmatched after 10 minutes
  /// it shows up in [watchPendingPayments]. Returns the pending id.
  Future<String> startPayment(
    Purchase purchase, {
    required String suggestedMethodId,
  });

  /// One event per SMS-confirmed payment, while the app is running.
  Stream<PaymentConfirmation> watchConfirmations();
  Stream<List<PendingPayment>> watchPendingPayments();
  Future<void> resolvePendingPayment(
    String id, {
    required bool paid,
    String? methodId,
  });

  // App PIN (in addition to biometrics) and updates
  Future<bool> hasPin();
  Future<void> setPin(String? pin);

  /// Digits in the PIN (4-6), for the lock screen's dots. Null when there is
  /// no PIN, or for a PIN set before 0.2.2: then show dots as they're typed.
  Future<int?> pinLength();
  Future<bool> unlockWithPin(String pin);

  /// After 5 wrong PINs: how long until the next try is allowed (30 s,
  /// doubling, up to 1 h). Null when a PIN can be tried now. While locked out,
  /// [unlockWithPin] returns false without checking.
  Future<Duration?> pinRetryIn();

  /// Time since the phone started, sleep included. The phone's settings can't
  /// change it, unlike the clock, so the app lock times its 30 s relock with it.
  /// Null when unknown: then relock as if the time had passed.
  Future<Duration?> sinceBoot();

  /// Saved Settings → Appearance choice. [AppThemeMode.light] until set.
  Future<AppThemeMode> themeMode();
  Future<void> setThemeMode(AppThemeMode mode);

  /// Settings → Privacy, "Allow screenshots". Off by default: screenshots and
  /// the recent-apps preview are blocked because every screen shows money.
  /// On lets testers send screenshots; it applies at once.
  Future<bool> screenshotsAllowed();
  Future<void> setScreenshotsAllowed(bool allowed);
  Future<UpdateInfo?> checkForUpdate();

  /// Opens the release page to download [update].
  Future<void> openUpdate(UpdateInfo update);

  // Cards and accounts found in SMS (onboarding and Cards)
  /// Saving a card or account with the same last 4 moves its transactions to it.
  Stream<List<DetectedMethod>> watchDetectedMethods();
  Future<void> dismissDetectedMethod(String id);

  // Money left on the table
  Stream<MissedSavingsReport> watchMissedSavings(DateTime from, DateTime to);

  // Checkout helper (behind a flag)
  Stream<CheckoutHelperStatus> watchCheckoutHelper();
  Future<void> setCheckoutApp(String packageName, bool enabled);
  Future<void> openAccessibilitySettings();

  // Data freshness, shown in Settings and on every suggestion
  Future<({String version, DateTime fetchedAt})> catalogueInfo();

  /// Installed app version (e.g. "0.1.5"), or null when unavailable (web/tests).
  Future<String?> appVersion();

  /// True in the "lite" APK, built without SMS and Accessibility so Play Protect
  /// lets it install when sideloaded. Hide SMS steps and the checkout helper.
  Future<bool> isLiteBuild();
}
