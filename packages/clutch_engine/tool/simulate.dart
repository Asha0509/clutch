// Does the card choice gain people money? Two simulated years on the real
// engine and catalogue, counting only what is really earned: rewards, fees,
// fuel waivers, and milestones and fee waivers when they are reached.
// Not counted: limited-time offers, UPI, rent, perks, card fees paid.
//
//   dart compile exe tool/simulate.dart -o /tmp/sim     (dart run is much slower)
//   TZ=UTC /tmp/sim <catalogue.json> [card sets per level, default 40] [seed] [chooser.json]
//
// chooser.json: a second catalogue that picks the cards while the first one
// counts what was earned, to see what a catalogue change is worth.
// Compile with -DBLIND=true for people whose spending Clutch can't see.
//
// Same seed = same people, so run it before and after an engine change.
// Spending patterns are assumptions: use it to compare versions of the engine,
// never to promise anyone a gain.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:clutch_engine/clutch_engine.dart';

typedef Shop = ({Merchant m, PayChannel ch, double share, int perMonth});

Shop shop(
  String name,
  SpendCategory cat,
  String mcc,
  double share,
  int perMonth, {
  bool online = false,
}) => (
  m: Merchant(name: name, category: cat, mcc: mcc, confidence: 0.95),
  ch: online ? PayChannel.online : PayChannel.cardTap,
  share: share,
  perMonth: perMonth,
);

final shops = [
  shop('Amazon', SpendCategory.other, '5399', .14, 4, online: true),
  shop('Flipkart', SpendCategory.other, '5399', .08, 2, online: true),
  shop('Myntra', SpendCategory.fashion, '5651', .04, 1, online: true),
  shop('Swiggy', SpendCategory.dining, '5812', .06, 6, online: true),
  shop('Zomato', SpendCategory.dining, '5812', .04, 4, online: true),
  shop('Blinkit', SpendCategory.grocery, '5411', .06, 5, online: true),
  shop('Corner Supermarket', SpendCategory.grocery, '5411', .10, 4),
  shop('Family Restaurant', SpendCategory.dining, '5812', .07, 3),
  shop('City Fuels', SpendCategory.fuel, '5541', .08, 3),
  shop(
    'State Electricity',
    SpendCategory.utilities,
    '4900',
    .06,
    1,
    online: true,
  ),
  shop('Phone Company', SpendCategory.telecom, '4814', .03, 1, online: true),
  shop('MakeMyTrip', SpendCategory.travel, '4722', .08, 1, online: true),
  shop('Uber', SpendCategory.travel, '4121', .03, 6, online: true),
  shop('Neighbourhood Pharmacy', SpendCategory.pharmacy, '5912', .03, 2),
  shop('Clothing Shop', SpendCategory.fashion, '5651', .10, 3),
];

final start = DateTime(2027);
const months = 24;

List<Purchase> spending(int monthlyRupees, Random r) {
  // Each person leans towards some shops.
  final taste = [for (final s in shops) s.share * (0.4 + 1.2 * r.nextDouble())];
  final sum = taste.reduce((a, b) => a + b);
  final out = <Purchase>[];
  for (var m = 0; m < months; m++) {
    for (final (i, s) in shops.indexed) {
      for (var k = 0; k < s.perMonth; k++) {
        final amount =
            monthlyRupees *
            taste[i] /
            sum /
            s.perMonth *
            (0.6 + 0.8 * r.nextDouble());
        out.add(
          Purchase(
            amountPaise: max(1, amount.round()) * 100,
            merchant: s.m,
            channel: s.ch,
            at: DateTime(
              2027,
              1 + m,
              1 + r.nextInt(28),
              9 + r.nextInt(12),
              r.nextInt(60),
            ),
          ),
        );
      }
    }
  }
  return out..sort((a, b) => a.at.compareTo(b.at));
}

typedef Pick = String Function(Purchase p, TrackerState s);

/// ₹ a year (in paise) really earned when [pick] chooses the card.
int earned(List<Purchase> buys, Wallet w, Catalogue c, Pick pick) {
  final pays = <ConfirmedPayment>[];
  final state = TrackerState(payments: pays);
  final progress = <(String, String, DateTime), int>{};
  var total = 0;

  /// Full value once, when the period's total reaches the target.
  void move(
    String card,
    String id,
    DateTime from,
    int step,
    int target,
    int value,
  ) {
    final key = (card, id, from);
    final before = progress[key] ?? 0;
    progress[key] = before + step;
    if (before < target && before + step >= target) total += value;
  }

  for (final (i, p) in buys.indexed) {
    final id = pick(p, state);
    final card = w.card(id)!;
    final rules = c.card(card.catalogueCardId, at: p.at)!;
    final t = score(Method.card(card, rules), p, w, state, c, p.at);
    total += t.rewards + t.fuelWaiver - t.fees;
    pays.add(ConfirmedPayment(id: '$i', purchase: p, methodId: id));
    if (rules.milestoneExcludedMccs.contains(p.merchant.mcc)) continue;
    for (final ms in rules.milestones) {
      final from = milestoneRange(ms.period, p.at, card).start;
      if (ms.isCount) {
        if (p.amountPaise < (ms.minPaymentPaise ?? 0)) continue;
        move(id, ms.id, from, 1, ms.paymentsNeeded!, ms.valuePaise ?? 0);
      } else {
        move(id, ms.id, from, p.amountPaise, ms.spendPaise, ms.valuePaise ?? 0);
      }
    }
    final waiver = rules.fee.waiverSpendPaise ?? 0;
    if (waiver > 0) {
      final from = feeYear(p.at, card.anniversaryMonth).start;
      move(id, 'fee', from, p.amountPaise, waiver, rules.fee.annualPaise ?? 0);
    }
  }
  return total * 12 ~/ months;
}

/// Clutch minus the best single card, minus the note, and Clutch itself (₹ a year).
typedef Result = ({int vsBest, int vsNote, int own});

Catalogue load(String path) {
  final json =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  json['offers'] = <dynamic>[];
  // Only the stores used here: the same answers, many times faster.
  final all = Catalogue.fromJson(json);
  final used = {for (final s in shops) merchantIdOf(all, s.m)};
  (json['merchants'] as List).removeWhere(
    (m) => !used.contains((m as Map)['id']),
  );
  return Catalogue.fromJson(json);
}

Result simulate(Catalogue c, int level, Random r, Catalogue chooser) {
  // By bank first, so a bank with many cards doesn't fill every wallet.
  final byBank = <String, List<CatalogueCard>>{};
  for (final card in c.currentCards(at: start)) {
    if (card.isDebit || card.earn.isEmpty) continue;
    (byBank[card.bank] ??= []).add(card);
  }
  final banks = byBank.keys.toList()..sort();
  final w = Wallet(
    cards: [
      for (final b in (banks..shuffle(r)).take(3))
        () {
          final card = byBank[b]![r.nextInt(byBank[b]!.length)];
          return UserCard(
            id: card.id,
            catalogueCardId: card.id,
            bank: b,
            name: card.name,
            last4: '0000',
            network: CardNetwork.visa,
            billingDay: 1 + r.nextInt(28),
            dueDay: 1 + r.nextInt(28),
            anniversaryMonth: 1 + r.nextInt(12),
          );
        }(),
    ],
  );
  final buys = spending(level, r);

  // "Which card at which shop", from the reward rules, never changed.
  final note = <String, String>{};
  for (final s in shops) {
    final typical = Purchase(
      amountPaise: (level * s.share / s.perMonth).round() * 100,
      merchant: s.m,
      channel: s.ch,
      at: start,
    );
    int steady(UserCard u) {
      final t = score(
        Method.card(u, c.card(u.catalogueCardId, at: start)),
        typical,
        w,
        const TrackerState(),
        c,
        start,
      );
      return t.rewards + t.fuelWaiver - t.fees;
    }

    note[s.m.name] = w.cards.reduce((a, b) => steady(b) > steady(a) ? b : a).id;
  }

  final clutch = earned(
    buys,
    w,
    c,
    (p, s) => recommend(
      p,
      w,
      const bool.fromEnvironment('BLIND') ? const TrackerState() : s,
      chooser,
      p.at,
    ).best.methodId,
  );
  final best = [
    for (final u in w.cards) earned(buys, w, c, (_, _) => u.id),
  ].reduce(max);
  final byNote = earned(buys, w, c, (p, _) => note[p.merchant.name]!);
  return (
    vsBest: (clutch - best) ~/ 100,
    vsNote: (clutch - byNote) ~/ 100,
    own: clutch ~/ 100,
  );
}

Future<void> main(List<String> args) async {
  final path = args[0];
  final sets = args.length > 1 ? int.parse(args[1]) : 40;
  final seed = args.length > 2 ? int.parse(args[2]) : 1;
  const workers = 4;
  stdout.writeln(
    'catalogue ${load(path).version}, $sets card sets a level, seed $seed. Rupees a year, Clutch minus:\n'
    'level  | best card avg | note avg | note median | worse than note by >50 | worst | Clutch avg',
  );
  for (final level in [25000, 50000, 100000]) {
    final parts = await Future.wait([
      for (var k = 0; k < workers; k++)
        Isolate.run(() {
          final c = load(path);
          final chooser = args.length > 3 ? load(args[3]) : c;
          return [
            for (var n = k; n < sets; n += workers)
              simulate(c, level, Random(seed * 1000003 + level + n), chooser),
          ];
        }),
    ]);
    final all = parts.expand((x) => x).toList();
    int avg(int Function(Result) f) =>
        all.map(f).reduce((a, b) => a + b) ~/ all.length;
    final note = all.map((x) => x.vsNote).toList()..sort();
    stdout.writeln(
      '${'$level'.padRight(6)} | ${avg((x) => x.vsBest)} | ${avg((x) => x.vsNote)} | ${note[note.length ~/ 2]} | '
      '${note.where((d) => d < -50).length} of $sets | ${note.first} | ${avg((x) => x.own)}',
    );
  }
}
