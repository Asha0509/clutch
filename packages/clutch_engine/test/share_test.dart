import 'dart:convert';
import 'dart:io';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

void main() {
  final c = Catalogue.fromJson(
    jsonDecode(File('test/fixtures/catalogue_example.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('a product link: store from the domain, amount from the text', () {
    final r = parseShared(
      'Check out boAt Airdopes for ₹1,299 https://www.amazon.in/dp/B0XYZ',
      c,
    );
    expect((r.store?.id, r.amountPaise), ('amazon', 129900));
  });

  test('a store name in plain text; no amount', () {
    final r = parseShared('Ordering dinner on Swiggy tonight', c);
    expect((r.store?.id, r.amountPaise), ('swiggy', null));
  });

  test('nothing known', () {
    final r = parseShared('hello', c);
    expect((r.store, r.amountPaise), (null, null));
  });
}
