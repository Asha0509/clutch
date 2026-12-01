import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';

import '../data/catalogue_store.dart';
import '../data/categoriser_loader.dart';
import '../data/db.dart';
import '../data/platform/background.dart';
import '../data/platform/notifications.dart';
import '../data/real_repository.dart';
import '../ui/providers.dart';
import 'providers.dart';
import 'router.dart';

/// Opens the database, picks the real repository, starts background work.
Future<({List<Override> overrides, GoRouter router})> bootstrap() async {
  final db = ClutchDb();
  final repo = RealClutchRepository(
    db,
    CatalogueStore(db),
    loadCategoriser: loadCategoriser,
  );
  final notifier = AlertNotifier();
  final router = buildRouter(initialLocation: await notifier.launchLink());

  await notifier.init(onTap: router.go);
  unawaited(notifier.requestPermission());
  unawaited(scheduleBackgroundWork());
  // On app open: fetch the catalogue if the last check is over 6 h old,
  // then notify and redraw the widget.
  unawaited(runBackgroundTask(taskCatalogue, repo, notifier));

  return (
    router: router,
    overrides: <Override>[
      databaseProvider.overrideWithValue(db),
      realRepositoryProvider.overrideWithValue(repo),
      notifierProvider.overrideWithValue(notifier),
      // The UI reads only this provider: real data, no UI change needed.
      clutchRepositoryProvider.overrideWithValue(repo),
    ],
  );
}
