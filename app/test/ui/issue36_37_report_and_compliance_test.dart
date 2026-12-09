import 'package:clutch/ui/components/components.dart';
import 'package:clutch/ui/screens/cards/card_detail_screen.dart';
import 'package:clutch/ui/screens/home/home_screen.dart';
import 'package:clutch/ui/screens/insights/clutch_report_screen.dart';
import 'package:clutch/ui/screens/insights/insights_screen.dart';
import 'package:clutch/ui/screens/onboarding/onboarding_screen.dart';
import 'package:clutch/ui/screens/settings/settings_screen.dart';
import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _ReportComplianceRepo extends FakeClutchRepository {
  _ReportComplianceRepo({this.shortHistory = false, this.insuranceCardDetail})
    : super(now: fixedTestNow);

  final bool shortHistory;
  final CardDetail? insuranceCardDetail;
  final List<Uri> openedLinks = [];

  @override
  Future<bool> openLink(Uri url) async {
    openedLinks.add(url);
    return true;
  }

  @override
  Future<NewCards> newCards() async {
    if (shortHistory) {
      return const NewCards(daysKnown: 14, daysNeeded: 60, paymentsChecked: 0);
    }
    return super.newCards();
  }

  @override
  Stream<MissedSavingsReport> watchMissedSavings(DateTime from, DateTime to) {
    if (shortHistory) {
      return Stream.value(
        MissedSavingsReport(
          from: from,
          to: to,
          transactionsChecked: 0,
          earnedPaise: 0,
          bestPaise: 0,
        ),
      );
    }
    return super.watchMissedSavings(from, to);
  }

  @override
  Stream<BankFeed> watchBankFeed() {
    if (shortHistory) return Stream.value(const BankFeed());
    return super.watchBankFeed();
  }

  @override
  Future<RenewalAdvice?> renewalAdvice(String cardId) async {
    if (shortHistory) return null;
    return super.renewalAdvice(cardId);
  }

  @override
  Stream<CardDetail> watchCardDetail(String cardId) =>
      insuranceCardDetail != null
      ? Stream.value(insuranceCardDetail!)
      : super.watchCardDetail(cardId);
}

void main() {
  group('Issue #36 — Your Clutch report', () {
    testWidgets(
      'opens from Insights, renders all 6 sections, switches period, and opens share sheet',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _ReportComplianceRepo();

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const InsightsScreen()),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Your Clutch report'),
          find.byType(ListView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Your Clutch report'));
        await tester.pumpAndSettle();

        expect(find.text('Your Clutch report'), findsOneWidget);
        expect(find.text('Gained so far'), findsOneWidget);
        expect(find.text('Last 30 days'), findsOneWidget);

        // Switch period to 90 days.
        await tester.tap(find.text('90 days'));
        await tester.pumpAndSettle();
        expect(find.text('Last 90 days'), findsOneWidget);

        // Verify remaining sections render.
        for (final heading in const [
          'Missed',
          'Bank changes that affect you',
          'Your cards',
          'A card worth getting',
          'Next 3 things to do',
        ]) {
          await tester.dragUntilVisible(
            find.text(heading),
            find.byType(ListView),
            const Offset(0, -250),
          );
          expect(find.text(heading), findsOneWidget);
        }
        expect(find.text('Suggestion'), findsOneWidget);

        // Open share sheet.
        await tester.tap(find.text('Share'));
        await tester.pumpAndSettle();
        expect(find.text('Share your report'), findsOneWidget);
        expect(find.text('Copy summary'), findsOneWidget);
      },
    );

    testWidgets(
      'too little history shows weeks message and hides empty sections',
      (tester) async {
        await setViewport(tester, const Size(390, 844));
        final repo = _ReportComplianceRepo(shortHistory: true);

        await tester.pumpWidget(
          buildTestApp(repository: repo, child: const ClutchReportScreen()),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('2 weeks of payments so far'),
          findsOneWidget,
        );
        expect(find.text('Gained so far'), findsOneWidget);
        expect(find.text('Missed'), findsNothing);
        expect(find.text('Bank changes that affect you'), findsNothing);
        expect(find.text('Your cards'), findsNothing);
        expect(find.text('A card worth getting'), findsNothing);
        expect(find.text('Next 3 things to do'), findsNothing);
      },
    );
  });

  group(
    'Issue #37 — Compliance wording, privacy link, share card, insurance',
    () {
      testWidgets(
        'SavingsShareSheet uses estimate wording and drops We collect',
        (tester) async {
          await setViewport(tester, const Size(390, 844));
          String? copied;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, (call) async {
                if (call.method == 'Clipboard.setData') {
                  copied = (call.arguments as Map)['text'] as String?;
                }
                return null;
              });
          addTearDown(() {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(SystemChannels.platform, null);
          });

          await tester.pumpWidget(
            buildTestApp(
              child: Builder(
                builder: (context) => Scaffold(
                  body: FilledButton(
                    onPressed: () => showSavingsShareSheet(
                      context,
                      savedThisMonthPaise: rupees(1450),
                    ),
                    child: const Text('Open share'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open share'));
          await tester.pumpAndSettle();

          expect(find.textContaining('We collect'), findsNothing);
          await tester.tap(find.text('Copy summary'));
          await tester.pumpAndSettle();

          expect(
            copied,
            contains(
              'Clutch estimates I got ₹1,450 more from my cards this month.',
            ),
          );
          expect(copied, isNot(contains('We collect')));
        },
      );

      testWidgets('HomeScreen info tap shows estimate disclaimer dialog', (
        tester,
      ) async {
        await setViewport(tester, const Size(390, 844));
        await tester.pumpWidget(buildTestApp(child: const HomeScreen()));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('How savings are estimated'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "Estimates from bank rules and your past payments, compared with your default card. Your bank's statement is final.",
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'SettingsScreen shows debug report note, Privacy policy link, and About disclaimer',
        (tester) async {
          await setViewport(tester, const Size(390, 844));
          final repo = _ReportComplianceRepo();

          await tester.pumpWidget(
            buildTestApp(repository: repo, child: const SettingsScreen()),
          );
          await tester.pumpAndSettle();

          await tester.dragUntilVisible(
            find.text('Share debug report'),
            find.byType(ListView),
            const Offset(0, -250),
          );
          expect(
            find.text(
              'Includes your cards (bank and name), settings and redacted errors. Nothing is sent unless you share it.',
            ),
            findsOneWidget,
          );

          await tester.dragUntilVisible(
            find.text('Privacy policy'),
            find.byType(ListView),
            const Offset(0, -250),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Privacy policy'));
          await tester.pumpAndSettle();
          expect(repo.openedLinks, hasLength(1));

          await tester.dragUntilVisible(
            find.textContaining('not affiliated with'),
            find.byType(ListView),
            const Offset(0, -250),
          );
          expect(find.textContaining('not affiliated with'), findsOneWidget);
        },
      );

      testWidgets(
        'OnboardingScreen has Example label and updated privacy title',
        (tester) async {
          await setViewport(tester, const Size(390, 844));
          await tester.pumpWidget(
            buildTestApp(child: const OnboardingScreen()),
          );
          await tester.pumpAndSettle();

          expect(find.text('Example · Swiggy · ₹1,200'), findsOneWidget);
          expect(find.textContaining('the exact ₹ working'), findsNothing);

          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
          expect(
            find.text('Your spending stays on your phone.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'CardDetailScreen shows insurer disclaimer on insurance benefits',
        (tester) async {
          await setViewport(tester, const Size(390, 844));
          final repo = _ReportComplianceRepo(
            insuranceCardDetail: CardDetail(
              card: const UserCard(
                id: 'c1',
                catalogueCardId: 'hdfc-millennia',
                bank: 'HDFC',
                name: 'Millennia',
                last4: '4321',
                network: CardNetwork.visa,
                billingDay: 10,
                dueDay: 28,
                anniversaryMonth: 3,
              ),
              spentThisCyclePaise: rupees(10000),
              cycleStart: DateTime(2026, 11, 10),
              cycleEnd: DateTime(2026, 12, 9),
              nextDueDate: DateTime(2026, 12, 28),
              benefits: const [
                Benefit(
                  id: 'b-ins',
                  cardId: 'c1',
                  kind: BenefitKind.insurance,
                  title: 'Air accident cover',
                  detail: 'Up to ₹1 Cr cover.',
                  affinity: 0.8,
                ),
              ],
            ),
          );

          await tester.pumpWidget(
            buildTestApp(
              repository: repo,
              child: const CardDetailScreen(cardId: 'c1'),
            ),
          );
          await tester.pumpAndSettle();

          await tester.dragUntilVisible(
            find.text('Air accident cover'),
            find.byType(ListView),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              "Cover terms are set by the insurer; check the bank's policy document.",
            ),
            findsOneWidget,
          );
        },
      );
    },
  );
}
