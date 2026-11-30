import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  test('merchant QR with code and amount', () {
    final m = resolveMerchant(
      'upi://pay?pa=croma.retail@hdfcbank&pn=Croma%20Retail&mc=5732&am=2400.00&cu=INR',
      cat,
    );
    expect(m.name, 'Croma'); // the catalogue's name for a known store
    expect(m.category, SpendCategory.electronics);
    expect(m.mcc, '5732');
    expect(m.confidence, 0.9);
    expect(m.isPerson, isFalse);
    expect(m.qrAmountPaise, rupees(2400));
    expect(m.upiId, 'croma.retail@hdfcbank');
  });

  test('personal QR: no merchant code → person', () {
    final m = resolveMerchant(
      'upi://pay?pa=ravi.k@okaxis&pn=Ravi%20Kumar&cu=INR',
      cat,
    );
    expect(m.isPerson, isTrue);
    expect(m.name, 'Ravi Kumar');
    expect(m.category, SpendCategory.other);
    expect(m.confidence, 0);
    expect(m.qrAmountPaise, isNull);
  });

  test('mc=0000 is not a merchant code', () {
    final m = resolveMerchant('upi://pay?pa=x@ybl&pn=X&mc=0000', cat);
    expect(m.isPerson, isTrue);
    expect(m.mcc, isNull);
  });

  test('upper-case scheme and keys, any order; known handle prefix', () {
    final m = resolveMerchant('UPI://PAY?pn=Swiggy&PA=swiggy@icici', cat);
    expect(m.isPerson, isFalse);
    expect(m.mcc, '5812'); // from the merchant table
    expect(m.category, SpendCategory.dining);
    expect(m.confidence, 0.95);
  });

  test('bad percent-escape in the name still parses', () {
    final m = resolveMerchant(
      'upi://pay?pa=shop@ybl&pn=50%+Off Store&mc=5411',
      cat,
    );
    expect(m.name, '50% Off Store');
    expect(m.category, SpendCategory.grocery);
  });

  test('unknown code and store: categoriser at ≥ 0.7, else ask', () {
    const raw = 'upi://pay?pa=fun@ybl&pn=Fun%20Zone&mc=7999';
    final yes = resolveMerchant(
      raw,
      cat,
      categoriser: (_) =>
          (category: SpendCategory.entertainment, confidence: 0.8),
    );
    expect(yes.category, SpendCategory.entertainment);
    expect(yes.confidence, 0.8);
    expect(yes.isPerson, isFalse);

    final no = resolveMerchant(
      raw,
      cat,
      categoriser: (_) =>
          (category: SpendCategory.entertainment, confidence: 0.6),
    );
    expect(no.category, SpendCategory.other);
    expect(no.confidence, 0);
  });

  test('typed store name: matched by name, never a person', () {
    final m = resolveMerchant('swiggy', cat);
    expect(m.name, 'Swiggy');
    expect(m.category, SpendCategory.dining);
    expect(m.isPerson, isFalse);
    final unknown = resolveMerchant('Some New Cafe', cat);
    expect(unknown.category, SpendCategory.other);
    expect(unknown.isPerson, isFalse);
  });

  test('invalid amount is ignored', () {
    expect(parseUpi('upi://pay?pa=a@b&am=abc')!.amountPaise, isNull);
    expect(parseUpi('upi://pay?pn=NoPayee'), isNull);
    expect(parseUpi('https://example.com'), isNull);
  });

  test('store search: prefix matches first', () {
    final names = searchMerchants(cat, 'a').map((m) => m.id).toList();
    expect(names.first, 'amazon');
  });
}
