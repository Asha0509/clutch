import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  final model = MerchantCategoriser.fromJson(
    jsonDecode(File('assets/categoriser.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('char_wb n-grams match scikit-learn', () {
    // Python: TfidfVectorizer(analyzer='char_wb', ngram_range=(2,3)).build_analyzer()("Ab  c")
    expect(charWbNgrams('Ab  c', 2, 3).toList(), [
      ' a', 'ab', 'b ', ' ab', 'ab ', ' c', 'c ', ' c ', //
    ]);
  });

  test('same answers as Python on 50 held-out names', () {
    final cases =
        jsonDecode(
              File('test/fixtures/categoriser_parity.json').readAsStringSync(),
            )
            as List;
    for (final c in cases.cast<Map<String, dynamic>>()) {
      final r = model(c['name'] as String)!;
      expect(r.category.name, c['category'], reason: c['name'] as String);
      expect(r.confidence, closeTo(c['confidence'] as double, 1e-6));
    }
  });

  test('plugs into resolveMerchant; asks below 0.7', () {
    final m = resolveMerchant(
      'upi://pay?pa=q1234@ybl&pn=Sri%20Lakshmi%20Medicals&mc=1234',
      cat,
      categoriser: model.call,
    );
    // Either a confident guess or "ask the user": never a low-confidence guess.
    expect(
      m.confidence == 0 || m.confidence >= 0.7,
      isTrue,
      reason: '${m.category} ${m.confidence}',
    );
  });
}
