import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../catalogue_store.dart';
import '../categoriser_loader.dart';
import '../db.dart';
import '../real_ledger.dart';
import '../real_repository.dart';
import 'error_log.dart';
import 'notifications.dart';
import 'widget_data.dart';

const taskCatalogue = 'catalogue-refresh';
const taskNightly = 'nightly-refresh';
const taskDidYouPay = 'did-you-pay';

/// Started by [SmsArrived] (Android) when a bank SMS comes in, app open or not.
const taskSmsArrived = 'sms-arrived';

/// Every 30 min while Gmail is connected: small payments come only by email.
const taskMail = 'mail';

/// Runs in a background isolate started by WorkManager.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    final db = await ClutchDb.open();
    try {
      final repo = RealClutchRepository(
        db,
        CatalogueStore(db),
        loadCategoriser: loadCategoriser,
      );
      await runBackgroundTask(task, repo, AlertNotifier());
      return true;
    } on Object catch (e, s) {
      await ErrorLog.add(e, s);
      return false;
    } finally {
      await db.close();
    }
  });
}

/// Refreshes the catalogue (conditional GET), notifies new alerts and
/// redraws the widget. Shared by WorkManager and app start.
Future<void> runBackgroundTask(
  String task,
  RealClutchRepository repo,
  AlertNotifier notifier,
) async {
  final now = DateTime.now();
  await notifier.init();
  // Read SMS that arrived while the app was closed first, so a payment the
  // bank already confirmed doesn't get a "Did you pay?".
  // A payment the SMS confirms here gets its "Paid with … saved" now: the
  // app may be closed, so nothing else would show it. Same notification id
  // as the app's own, so it never shows twice.
  final shown = <Future<void>>[];
  final sub = repo.watchConfirmations().listen(
    (c) => shown.add(notifier.showConfirmation(c)),
  );
  try {
    await repo.syncSms();
  } on Object {
    // no SMS access: fall through to the manual "Did you pay?"
  }
  try {
    // Small payments may come only by email (no SMS for ₹500 and below
    // from January 2027). Silent: never shows Google's screen here.
    await repo.syncGmail();
  } on Object {
    // offline or Google took the permission back
  } finally {
    await sub.cancel();
    await Future.wait(shown);
  }
  for (final p in await repo.takeOverduePayments()) {
    await notifier.showDidYouPay(p);
  }
  if (task == taskDidYouPay || task == taskSmsArrived || task == taskMail) {
    return;
  }
  await repo.catalogue.refresh(now: now);
  for (final a in await repo.takeUnnotifiedAlerts()) {
    await notifier.show(a);
  }
  final note = await repo.takeWeeklyNote();
  if (note != null) await notifier.showNote(7, note);
  if (await repo.takeBackupReminder()) {
    await notifier.showNote(8, (
      title: 'Back up your Clutch data',
      body:
          'It lives only on this phone. Save an encrypted backup in Settings.',
      link: '/settings',
    ));
  }
  await writeWidget(await repo.widgetSnapshot(), now);
  await repo.writeCheckoutHints();
}

/// Catalogue every 6 h (network needed); widget and alerts nightly; bank
/// email every 30 min while [gmail] is connected.
Future<void> scheduleBackgroundWork({bool gmail = false}) async {
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    taskCatalogue,
    taskCatalogue,
    frequency: const Duration(hours: 6),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
  final now = DateTime.now();
  final midnight = DateTime(now.year, now.month, now.day + 1, 0, 5);
  await Workmanager().registerPeriodicTask(
    taskNightly,
    taskNightly,
    frequency: const Duration(hours: 24),
    initialDelay: midnight.difference(now),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
  if (gmail) {
    await Workmanager().registerPeriodicTask(
      taskMail,
      taskMail,
      frequency: const Duration(minutes: 30),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } else {
    await Workmanager().cancelByUniqueName(taskMail);
  }
}

/// After Pay: reads new bank SMS at +2 and +5 min (so "Paid with … saved"
/// shows even if Android closed Clutch), and at +11 min asks "Did you pay?"
/// if none matched.
Future<void> scheduleDidYouPay() async {
  final at = DateTime.now().millisecondsSinceEpoch;
  for (final d in [
    const Duration(minutes: 2),
    const Duration(minutes: 5),
    RealLedger.askAfter + const Duration(minutes: 1),
  ]) {
    await Workmanager().registerOneOffTask(
      '$taskDidYouPay-$at-${d.inMinutes}',
      taskDidYouPay,
      initialDelay: d,
    );
  }
}
