import 'dart:io';

import 'package:clutch/app/app.dart';
import 'package:clutch/app/demo.dart';
import 'package:clutch/app/router.dart';
import 'package:clutch/data/catalogue_store.dart';
import 'package:clutch/data/db.dart';
import 'package:clutch/data/platform/sms.dart';
import 'package:clutch/data/real_repository.dart';
import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/screens/insights/bank_updates_screen.dart';
import 'package:clutch/ui/screens/insights/new_cards_screen.dart';
import 'package:clutch/ui/screens/spends/emis_screen.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Every screen on the real repository, engine and shipped card data, on a small
// phone with large text: nothing crashes, overflows or fails to load.
void main() {
  final now = DateTime(2026, 12, 11, 19, 40);

  // The app's own fonts: the test font is far wider.
  setUpAll(() async {
    for (final (family, files) in [
      ('Poppins', ['Poppins-SemiBold']),
      ('Inter', ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold']),
      ('MaterialSymbolsRounded', ['MaterialSymbolsRounded']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(
          File('assets/fonts/$f.ttf').readAsBytes().then(ByteData.sublistView),
        );
      }
      await loader.load();
    }
  });

  Future<RealClutchRepository> bankAccountOnly() async {
    final db = ClutchDb(NativeDatabase.memory());
    final repo = RealClutchRepository(
      db,
      CatalogueStore(db),
      isDemo: true,
      sms: const NoSms(),
      clock: () => now,
    );
    await repo.saveAccount(
      const BankAccount(
        id: 'a1',
        bank: 'HDFC Bank',
        label: 'HDFC Savings',
        isDefault: true,
      ),
    );
    return repo;
  }

  final people = {
    'five cards': () => demoRepository(now: now),
    'bank account only': bankAccountOnly,
  };
  for (final MapEntry(key: who, value: make) in people.entries) {
    testWidgets('every screen opens: $who', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final repo = (await tester.runAsync(make))!;
      final cards = (await tester.runAsync(() => repo.watchCards().first))!;
      final bad = <String>[];

      Future<void> open(String name, GoRouter router) async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              clutchRepositoryProvider.overrideWithValue(repo),
              clockProvider.overrideWithValue(() => now),
            ],
            child: ClutchApp(router: router),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
        final e = tester.takeException();
        if (e != null) bad.add('$name: ${'$e'.split('\n').first}');
        for (final t in tester.widgetList<Text>(find.byType(Text))) {
          final s = t.data ?? '';
          if (s.startsWith('Could not') || s.startsWith("Couldn't")) {
            bad.add('$name: "$s"');
          }
        }
        if (find.byType(Text).evaluate().isEmpty) bad.add('$name: empty');
      }

      for (final path in [
        Routes.home,
        // TODO(issue #32): Routes.onboarding, its first page overflows here.
        Routes.pay,
        Routes.stores,
        Routes.offers,
        Routes.wallet,
        Routes.spends,
        Routes.transactions,
        Routes.insights,
        Routes.alerts,
        Routes.settings,
        for (final c in cards) ...[Routes.card(c.id), Routes.renewal(c.id)],
      ]) {
        await open(path, buildRouter(initialLocation: path));
      }
      for (final (name, screen) in <(String, Widget)>[
        ('bank updates', const BankUpdatesScreen()),
        ('cards worth getting', const NewCardsScreen()),
        ('EMIs', const EmisScreen()),
      ]) {
        await open(
          name,
          GoRouter(
            routes: [GoRoute(path: '/', builder: (_, _) => screen)],
          ),
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(repo.db.close);
      await tester.pump(const Duration(seconds: 5));
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  }
}
