import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

// ICICI Amazon Pay-style: 5% at Amazon for Prime members, 3% otherwise.
// Rule order matters: the Prime rule comes first, the plain rule after it.
void main() {
  final c = catalogue((j) {
    final card = (j['cards'] as List).first as Map<String, dynamic>;
    card['conditions'] = [
      {'id': 'amazon_prime', 'label': "I'm an Amazon Prime member"},
    ];
    (card['earn'] as List).insertAll(0, [
      {
        'match': {
          'merchants': ['amazon'],
          'requires': 'amazon_prime',
        },
        'label': 'Amazon, Prime',
        'rate_pct': 5,
      },
      {
        'match': {
          'merchants': ['amazon'],
        },
        'label': 'Amazon',
        'rate_pct': 3,
      },
    ]);
  });
  final rules = c.cards.first;
  final p = Purchase(
    amountPaise: rupees(1000),
    merchant: const Merchant(
      name: 'Amazon',
      category: SpendCategory.electronics,
    ),
    channel: PayChannel.online,
    at: DateTime(2026, 12, 3),
  );

  test('conditions parse and reach the summary', () {
    expect(rules.conditions.single.id, 'amazon_prime');
    expect(rules.summary.conditions.single.label, contains('Prime'));
  });

  test('condition on (default): the Prime rate applies', () {
    final r = matchingRule(rules, p, 'amazon');
    expect(r!.label, 'Amazon, Prime');
  });

  test('condition switched off: falls through to the plain rate', () {
    final r = matchingRule(
      rules,
      p,
      'amazon',
      conditionsOff: const {'amazon_prime'},
    );
    expect(r!.label, 'Amazon');
    final e = earn(
      rules,
      p,
      merchantId: 'amazon',
      capUsedUnits: 0,
      conditionsOff: const {'amazon_prime'},
    );
    expect(e.rule!.label, 'Amazon');
  });
}
