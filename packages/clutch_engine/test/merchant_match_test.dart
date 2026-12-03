import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'golden/fixture.dart';

// Real QRs rarely carry the exact brand name or a handle we have on file.
void main() {
  final c = catalogue((j) {
    for (final m in j['merchants'] as List) {
      (m as Map)['upi_handles'] = <String>[]; // like the live table today
    }
    (j['merchants'] as List).add({
      'id': 'air-india-express',
      'names': ['Air India Express'],
      'category': 'travel',
    });
    (j['merchants'] as List).add({
      'id': 'ms',
      'names': ['M&S'],
      'category': 'fashion',
    });
  });
  String? id({String? vpa, String? name}) =>
      findMerchant(c, vpa: vpa, name: name)?.id;

  test('legal name with suffix', () {
    expect(id(name: 'SWIGGY LIMITED'), 'swiggy');
    expect(id(name: 'Amazon Pay India Pvt Ltd'), 'amazon');
    expect(id(name: 'Infiniti Retail Ltd'), 'croma');
  });

  test('longest known name wins', () {
    expect(id(name: 'AIR INDIA EXPRESS LTD'), 'air-india-express');
  });

  test('brand as the first word of the UPI ID', () {
    expect(id(vpa: 'swiggy.stores@axisbank'), 'swiggy');
    expect(id(vpa: 'Croma-12@ybl'), 'croma');
  });

  test('no false matches', () {
    expect(id(name: 'Swiggity Snacks'), isNull); // whole words only
    expect(id(name: 'M S Traders'), isNull); // too short to match by prefix
    expect(id(vpa: 'amazonia.cafe@okhdfc'), isNull);
    expect(id(vpa: 'raj@ybl'), isNull);
  });

  test('a scanned store QR is a merchant, not a person', () {
    final m = resolveMerchant(
      'upi://pay?pa=swiggy.stores@axisbank&pn=SWIGGY%20LIMITED',
      c,
    );
    expect(m.name, 'Swiggy');
    expect(m.isPerson, isFalse);
    expect(m.category, SpendCategory.dining);
  });
}
