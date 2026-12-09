// A lifetime-free card has no renewal: don't ask for its month, unless a
// milestone counts over the card's own year.
import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

CatalogueCard _card(Map<String, dynamic> extra) => CatalogueCard.fromJson({
  'id': 'x',
  'bank': 'Testbank',
  'name': 'X',
  'networks': ['visa'],
  'earn': <Object>[],
  'source': {'url': 'https://example.in', 'verified_at': '2026-12-09'},
  ...extra,
});

Map<String, dynamic> _fee(int? annual) => {
  'fee': {
    'annual_inr': annual,
    'source': {'url': 'https://example.in', 'verified_at': '2026-12-09'},
  },
};

void main() {
  test('lifetime free: no renewal month', () {
    expect(_card(_fee(0)).summary.asksRenewalMonth, isFalse);
  });

  test('a fee, or an unknown fee: ask', () {
    expect(_card(_fee(499)).summary.asksRenewalMonth, isTrue);
    expect(_card({}).summary.asksRenewalMonth, isTrue);
  });

  test('lifetime free with a card-year milestone: ask', () {
    final c = _card({
      ..._fee(0),
      'milestones': [
        {
          'id': 'year-5l',
          'spend_inr': 500000,
          'period': 'fee_year',
          'value_inr': 1000,
          'label': 'x',
          'source': {'url': 'https://example.in', 'verified_at': '2026-12-09'},
        },
      ],
    });
    expect(c.summary.asksRenewalMonth, isTrue);
  });
}
