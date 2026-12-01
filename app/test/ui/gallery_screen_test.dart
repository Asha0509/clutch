import 'package:clutch/ui/components/gallery_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('GalleryScreen renders all 7 signature components', (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(buildTestApp(child: const GalleryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('1. SuggestionPanel'), findsOneWidget);
    expect(find.text('Use HDFC Millennia · 4321'), findsOneWidget);
    expect(find.text('How we worked this out'), findsOneWidget);

    final listScrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('6. AlertRow'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('4. ProgressLine'), findsOneWidget);
    expect(find.text('5. AmountField'), findsOneWidget);
    expect(find.text('6. AlertRow'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('7. Money'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('7. Money'), findsOneWidget);
  });

  testWidgets('GalleryScreen opens WorkingSheet', (tester) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(buildTestApp(child: const GalleryScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('How we worked this out'));
    await tester.pumpAndSettle();

    expect(find.text('Total value'), findsOneWidget);
    expect(find.textContaining('Rules 2026.12.02-1'), findsOneWidget);
  });

  testWidgets('GalleryScreen golden light 390x844', tags: ['golden'], (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        themeMode: ThemeMode.light,
        child: const GalleryScreen(isDark: false),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(GalleryScreen),
      matchesGoldenFile('goldens/gallery_390x844_light.png'),
    );
  });

  testWidgets('GalleryScreen golden dark 390x844', tags: ['golden'], (
    tester,
  ) async {
    await setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        themeMode: ThemeMode.dark,
        child: const GalleryScreen(isDark: true),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(GalleryScreen),
      matchesGoldenFile('goldens/gallery_390x844_dark.png'),
    );
  });
}
