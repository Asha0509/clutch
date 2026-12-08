import 'package:clutch/data/platform/upi_handoff.dart';
import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const shop = Merchant(
    name: 'Our Name',
    category: SpendCategory.grocery,
    upiId: 'shop@ybl',
    mcc: '9999',
  );
  const bill =
      'upi://pay?pa=shop@ybl&pn=Ravi%20Stores&mc=5411&tr=BILL42&am=250.00&cu=INR&mode=15&sign=MEUC%2Bab%3D';
  const sticker =
      'upi://pay?pa=shop@ybl&pn=Ravi+Stores&mc=5411&tr=STORE7&mode=02&sign=abc';

  test('billing machine QR goes through exactly as printed', () {
    final u = upiPayUri(shop, amountPaise: 25000, scannedQr: bill);
    expect(u.toString(), bill);
  });

  test(
    'sticker: shop details and reference kept, amount added, no signature',
    () {
      final u = upiPayUri(shop, amountPaise: 12345, scannedQr: sticker);
      expect(
        u.toString(),
        'upi://pay?pa=shop%40ybl&pn=Ravi%20Stores&mc=5411&tr=STORE7&am=123.45&cu=INR',
      );
    },
  );

  test('without an amount the QR goes through as printed', () {
    expect(upiPayUri(shop, scannedQr: sticker).toString(), sticker);
  });

  test('a different amount from the bill drops the bill reference', () {
    final q = upiPayUri(shop, amountPaise: 10000, scannedQr: bill);
    expect(q.queryParameters, {
      'pa': 'shop@ybl',
      'pn': 'Ravi Stores',
      'mc': '5411',
      'am': '100.00',
      'cu': 'INR',
    });
  });

  test('an amount hidden behind an encoded name is the QR\'s own amount', () {
    const trick = 'upi://pay?pa=shop@ybl&pn=Shop&mc=5411&%61m=9999';
    expect(parseUpi(trick)!.amountPaise, 999900);
    final u = upiPayUri(shop, amountPaise: 50000, scannedQr: trick);
    expect('am='.allMatches(u.toString()), hasLength(1));
    expect(u.queryParameters['am'], '500.00');
    // A name that itself decodes to "&am=1" stays one name.
    final v = upiPayUri(
      shop,
      amountPaise: 50000,
      scannedQr: 'upi://pay?pa=shop@ybl&x%26am%3D1%26y=2',
    );
    expect(v.queryParametersAll['am'], ['500.00']);
    // '#' in a name would push our amount out of the link.
    final w = upiPayUri(
      shop,
      amountPaise: 50000,
      scannedQr: 'upi://pay?pa=shop@ybl&x#y=1',
    );
    expect(w.queryParameters['am'], '500.00');
    expect(w.hasFragment, isFalse);
  });

  test('no scan: built from the merchant', () {
    expect(
      upiPayUri(shop, amountPaise: 5).toString(),
      'upi://pay?pa=shop%40ybl&pn=Our%20Name&mc=9999&am=0.05&cu=INR',
    );
  });
}
