import 'dart:math' as math;
import 'dart:typed_data';

import 'package:clutch_contract/clutch_contract.dart';

/// Merchant name → spend category, from weights trained in `categoriser/`.
///
/// Repeats scikit-learn's `TfidfVectorizer(analyzer='char_wb')` then a
/// multinomial logistic regression: character n-gram counts × idf, L2
/// normalised, a dot product per class, then softmax. No ML runtime.
class MerchantCategoriser {
  MerchantCategoriser._(
    this._classes,
    this._minN,
    this._maxN,
    this._vocab,
    this._idf,
    this._coef,
    this._intercept,
  );

  factory MerchantCategoriser.fromJson(Map<String, dynamic> j) {
    final range = (j['ngram_range'] as List).cast<num>();
    return MerchantCategoriser._(
      [
        for (final c in (j['classes'] as List).cast<String>())
          SpendCategory.values.byName(c),
      ],
      range[0].toInt(),
      range[1].toInt(),
      (j['vocabulary'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      ),
      Float64List.fromList([
        for (final v in j['idf'] as List) (v as num).toDouble(),
      ]),
      [
        for (final row in j['coef'] as List)
          Float64List.fromList([
            for (final v in row as List) (v as num).toDouble(),
          ]),
      ],
      Float64List.fromList([
        for (final v in j['intercept'] as List) (v as num).toDouble(),
      ]),
    );
  }

  final List<SpendCategory> _classes;
  final int _minN;
  final int _maxN;
  final Map<String, int> _vocab;
  final Float64List _idf;
  final List<Float64List> _coef;
  final Float64List _intercept;

  /// Use as the engine's [Categoriser]: `categoriser: model.call`.
  ({SpendCategory category, double confidence})? call(String name) {
    final counts = <int, double>{};
    for (final gram in charWbNgrams(name, _minN, _maxN)) {
      final i = _vocab[gram];
      if (i != null) counts[i] = (counts[i] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    var norm = 0.0;
    counts.updateAll((i, c) => c * _idf[i]);
    for (final v in counts.values) {
      norm += v * v;
    }
    norm = math.sqrt(norm);

    final z = List<double>.generate(_classes.length, (c) {
      var s = _intercept[c];
      final row = _coef[c];
      counts.forEach((i, v) => s += row[i] * v / norm);
      return s;
    });
    final top = z.reduce(math.max);
    final e = [for (final v in z) math.exp(v - top)];
    final sum = e.fold(0.0, (a, b) => a + b);
    var best = 0;
    for (var c = 1; c < e.length; c++) {
      if (e[c] > e[best]) best = c;
    }
    return (category: _classes[best], confidence: e[best] / sum);
  }
}

/// scikit-learn's `char_wb` analyzer: lower-case, n-grams inside each word
/// padded with one space each side; a word shorter than n counts once.
Iterable<String> charWbNgrams(String text, int minN, int maxN) sync* {
  final clean = text.toLowerCase().replaceAll(RegExp(r'\s\s+'), ' ');
  for (final word in clean.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final w = [' ', ...word.runes.map(String.fromCharCode), ' '];
    for (var n = minN; n <= maxN; n++) {
      var offset = 0;
      yield w.sublist(0, math.min(n, w.length)).join();
      while (offset + n < w.length) {
        offset++;
        yield w.sublist(offset, offset + n).join();
      }
      if (offset == 0) break;
    }
  }
}
