import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:home_widget/home_widget.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue_store.dart';
import '../data/categoriser_loader.dart';
import '../data/db.dart';
import '../data/platform/background.dart';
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
  final db = ClutchDb();
  final repo = RealClutchRepository(
    db,
    CatalogueStore(db),
    loadCategoriser: loadCategoriser,
  );
  final notifier = AlertNotifier();
  // A notification tap opens its screen; a first launch (no cards) opens onboarding.
  final firstRun = (await repo.watchCards().first).isEmpty;
  final fromWidget = widgetRoute(
    await HomeWidget.initiallyLaunchedFromHomeWidget(),
  );
  final router = buildRouter(
    initialLocation:
        await notifier.launchLink() ??
        (firstRun ? Routes.onboarding : fromWidget),
  );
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
  _lifecycle = AppLifecycleListener(onResume: () => unawaited(repo.syncSms()));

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
