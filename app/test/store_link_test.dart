import 'package:clutch/data/real_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store names map to their sites; unknown stores get no button', () {
    expect(RealClutchRepository.storeLink('Amazon'), 'https://www.amazon.in/');
    expect(
      RealClutchRepository.storeLink('amazon.in'),
      'https://www.amazon.in/',
    );
    expect(
      RealClutchRepository.storeLink('Swiggy Instamart'),
      'https://www.swiggy.com/',
    );
    expect(RealClutchRepository.storeLink('Konar Stores'), isNull);
  });
}
