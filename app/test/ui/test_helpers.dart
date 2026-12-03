import 'dart:io';

import 'package:clutch/ui/providers.dart';
import 'package:clutch/ui/theme/clutch_theme.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

bool _fontsLoaded = false;

/// Loads the bundled Poppins, Inter, and Material Symbols Rounded fonts into
/// the Flutter test engine so goldens render real typography and icons.
Future<void> loadBundledFonts() async {
  if (_fontsLoaded) return;
  Future<ByteData> readFont(String relative) async {
    final bytes = await File(relative).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  final poppins = FontLoader('Poppins')
    ..addFont(readFont('assets/fonts/Poppins-SemiBold.ttf'));
  final inter = FontLoader('Inter')
    ..addFont(readFont('assets/fonts/Inter-Regular.ttf'))
    ..addFont(readFont('assets/fonts/Inter-Medium.ttf'))
    ..addFont(readFont('assets/fonts/Inter-SemiBold.ttf'));
  final icons = FontLoader('MaterialSymbolsRounded')
    ..addFont(readFont('assets/fonts/MaterialSymbolsRounded.ttf'));

  await Future.wait([poppins.load(), inter.load(), icons.load()]);
  _fontsLoaded = true;
}

final DateTime fixedTestNow = DateTime(2026, 12, 2, 19, 40);

/// Wraps [child] in a [ProviderScope] + [MaterialApp] with Clutch theme and
/// fixed viewport + text scale.
Widget buildTestApp({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  ClutchRepository? repository,
  double textScale = 1.0,
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      clutchRepositoryProvider.overrideWithValue(
        repository ?? FakeClutchRepository(now: fixedTestNow),
      ),
      clockProvider.overrideWithValue(() => fixedTestNow),
      // FakeLedger.watchConfirmations schedules a 3s Future.delayed timer;
      // keep widget tests deterministic unless testing confirmations directly.
      confirmationsProvider.overrideWith((_) => const Stream.empty()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ClutchTheme.light,
      darkTheme: ClutchTheme.dark,
      themeMode: themeMode,
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: widget!,
      ),
      home: child,
    ),
  );
}

/// Configures the test surface size to [size] at 1.0 DPR and resets on tearDown.
Future<void> setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
