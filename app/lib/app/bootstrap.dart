import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:home_widget/home_widget.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue_store.dart';
import '../data/categoriser_loader.dart';
import '../data/db.dart';
import '../data/platform/background.dart';
import '../data/platform/entry.dart';
import '../data/platform/notifications.dart';
import '../data/platform/widget_data.dart';
import '../data/real_repository.dart';
import '../ui/providers.dart';
import 'demo.dart';
import 'router.dart';

/// Opens the database, picks the real repository, starts background work.
///
/// [demo]: the same real app on an in-memory sample wallet (see demo.dart):
/// no background jobs, no permission prompts, nothing saved.
Future<({List<Override> overrides, GoRouter router})> bootstrap({
  bool demo = false,
}) async {
  if (demo) {
    final repo = await demoRepository();
    return (
      router: buildRouter(),
      overrides: <Override>[clutchRepositoryProvider.overrideWithValue(repo)],
    );
  }
  final db = await ClutchDb.open();
  final repo = RealClutchRepository(
    db,
    CatalogueStore(db),
    loadCategoriser: loadCategoriser,
    onPaymentStarted: () => unawaited(scheduleDidYouPay()),
  );
  final notifier = AlertNotifier();
  // A notification tap opens its screen; a first launch (no cards) opens onboarding.
  final firstRun = (await repo.watchCards().first).isEmpty;
  final fromWidget = widgetRoute(
    await HomeWidget.initiallyLaunchedFromHomeWidget(),
  );
  // Quick Settings tile or Share → Clutch.
  const entry = AppEntry();
  Future<String?> landing(Map<String, String>? launch) async {
    if (launch == null) return null;
    final pdf = launch['pdf'];
    if (pdf != null) repo.sharedStatementPath = pdf;
    return routeForLaunch(launch, await repo.catalogue.current());
  }

  final router = buildRouter(
    initialLocation:
        await notifier.launchLink() ??
        (firstRun
            ? Routes.onboarding
            : await landing(await entry.takeLaunch()) ?? fromWidget),
  );
  entry.launches.listen((l) async {
    final route = await landing(l);
    if (route != null) router.go(route);
  });
  // A widget tap while the app is running.
  HomeWidget.widgetClicked.listen((uri) {
    final route = widgetRoute(uri);
    if (route != null) router.go(route);
  });

  await notifier.init(onTap: router.go);
  unawaited(notifier.requestPermission());
  unawaited(scheduleBackgroundWork());
  // On app open: fetch the catalogue if the last check is over 6 h old,
  // then notify and redraw the widget.
  unawaited(runBackgroundTask(taskCatalogue, repo, notifier));
  // New bank SMS: read on open and whenever the app comes back.
  unawaited(repo.syncSms());
  repo.sms.arrivals.listen((_) => unawaited(repo.syncSms()));
  repo.watchConfirmations().listen(
    (c) => unawaited(notifier.showConfirmation(c)),
  );
  _lifecycle = AppLifecycleListener(
    onResume: () {
      unawaited(repo.syncSms());
      repo.checkoutHelperMaybeChanged();
    },
  );

  return (
    router: router,
    overrides: <Override>[
      // The UI reads only this provider: real data, no UI change needed.
      clutchRepositoryProvider.overrideWithValue(repo),
    ],
  );
}

// Kept alive for the app's lifetime.
// ignore: unused_element
AppLifecycleListener? _lifecycle;
