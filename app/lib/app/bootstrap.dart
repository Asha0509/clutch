import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show FlutterError;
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
import '../data/usage.dart';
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
  final notifier = AlertNotifier();
  late final RealClutchRepository repo;
  repo = RealClutchRepository(
    db,
    CatalogueStore(db),
    loadCategoriser: loadCategoriser,
    onPaymentStarted: () => unawaited(scheduleDidYouPay()),
    onDataDeleted: () async {
      await notifier.clear();
      await _redrawWidget(repo);
    },
  );
  // A notification tap opens its screen; a first launch opens onboarding.
  final firstRun = await repo.needsSetup();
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
    // Setup first: another app can fake a notification tap (audit run-2).
    initialLocation: firstRun
        ? Routes.onboarding
        : await notifier.launchLink() ??
              await landing(await entry.takeLaunch()) ??
              fromWidget,
  );
  entry.launches.listen((l) async {
    final route = await landing(l);
    if (route != null) router.go(route);
  });
  if (firstRun) {
    var inSetup = false;
    router.routerDelegate.addListener(() {
      final at = router.routerDelegate.currentConfiguration.uri.path;
      if (inSetup && at == Routes.home) {
        unawaited(repo.setupDone());
        // Ask once the cards are in, so the reason (due dates) is clear.
        unawaited(notifier.requestPermission());
      }
      inSetup = at == Routes.onboarding;
    });
  }
  // A widget tap while the app is running.
  HomeWidget.widgetClicked.listen((uri) {
    final route = widgetRoute(uri);
    if (route != null) router.go(route);
  });

  await notifier.init(onTap: router.go);
  if (!firstRun) unawaited(notifier.requestPermission());
  unawaited(
    repo.gmailConnected().then((g) => scheduleBackgroundWork(gmail: g)),
  );
  // On app open: fetch the catalogue if the last check is over 6 h old,
  // then notify and redraw the widget.
  unawaited(runBackgroundTask(taskCatalogue, repo, notifier));
  // New bank SMS and email: read on open and whenever the app comes back.
  // Closed: SmsArrived (Android) and the 30-min mail job read them.
  Future<void> syncMessages() async {
    await repo.syncSms();
    await repo.syncGmail();
  }

  unawaited(syncMessages());
  repo.sms.arrivals.listen((_) => unawaited(repo.syncSms()));
  repo.watchConfirmations().listen(
    (c) => unawaited(notifier.showConfirmation(c)),
  );
  final session = Stopwatch()..start();
  unawaited(repo.reportUsage());
  _countScreens(router, repo.usage);
  final onError = FlutterError.onError;
  FlutterError.onError = (d) {
    onError?.call(d);
    unawaited(repo.usage.crash(d.exception, d.stack));
  };
  final onAsyncError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (e, s) {
    unawaited(repo.usage.crash(e, s));
    return onAsyncError?.call(e, s) ?? false;
  };
  _lifecycle = AppLifecycleListener(
    onPause: () {
      // Also right after a lock is switched on: the widget hides its amounts.
      unawaited(_redrawWidget(repo));
      final seconds = session.elapsed.inSeconds;
      session
        ..stop()
        ..reset();
      if (seconds > 0) {
        unawaited(repo.usage.log(UsageKind.session, 'seconds', count: seconds));
      }
    },
    onResume: () {
      session.start();
      unawaited(repo.reportUsage());
      unawaited(syncMessages());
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

Future<void> _redrawWidget(RealClutchRepository repo) async {
  try {
    await writeWidget(await repo.widgetSnapshot(), DateTime.now());
  } on Object {
    // the nightly job redraws it
  }
}

/// Counts screens by route pattern ("/card/:id"), never the actual address,
/// which can hold a shop or card.
void _countScreens(GoRouter router, Usage usage) {
  String? last;
  void count() {
    final now = router.routerDelegate.currentConfiguration.fullPath;
    if (now.isEmpty || now == last) return;
    last = now;
    unawaited(usage.log(UsageKind.screen, now));
  }

  router.routerDelegate.addListener(count);
}

// Kept alive for the app's lifetime.
// ignore: unused_element
AppLifecycleListener? _lifecycle;
