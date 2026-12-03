import 'package:clutch/data/real_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isNewerVersion compares numerically and ignores build numbers', () {
    expect(isNewerVersion('1.10.0', '1.9.2'), isTrue);
    expect(isNewerVersion('1.2.0', '1.2.0+5'), isFalse);
    expect(isNewerVersion('1.2', '1.2.0'), isFalse);
    expect(isNewerVersion('0.9.9', '1.0.0'), isFalse);
    expect(isNewerVersion('2.0.0', '1.99.99'), isTrue);
  });
}
