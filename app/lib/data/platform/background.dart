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
  try {
    await repo.syncSms();
  } on Object {
    // no SMS access: fall through to the manual "Did you pay?"
  }
  for (final p in await repo.takeOverduePayments()) {
    await notifier.showDidYouPay(p);
  }
  if (task == taskDidYouPay) return;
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

/// Catalogue every 6 h (network needed); widget and alerts nightly.
Future<void> scheduleBackgroundWork() async {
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
}

/// Checks for a bank SMS 11 minutes after Pay; "Did you pay?" if none.
Future<void> scheduleDidYouPay() => Workmanager().registerOneOffTask(
  '$taskDidYouPay-${DateTime.now().millisecondsSinceEpoch}',
  taskDidYouPay,
  initialDelay: RealLedger.askAfter + const Duration(minutes: 1),
);
