import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/geo_utils.dart';

void main() {
  test('geçerli Türkiye koordinatı kabul edilir', () {
    expect(isValidCoordinate(39.9334, 32.8597), isTrue);
  });

  test('null değerler geçersizdir', () {
    expect(isValidCoordinate(null, 32.0), isFalse);
    expect(isValidCoordinate(39.0, null), isFalse);
  });

  test('aralık dışı değerler geçersizdir', () {
    expect(isValidCoordinate(91, 0), isFalse);
    expect(isValidCoordinate(-91, 0), isFalse);
    expect(isValidCoordinate(0, 181), isFalse);
    expect(isValidCoordinate(0, -181), isFalse);
  });

  test('(0,0) null adası geçersizdir', () {
    expect(isValidCoordinate(0, 0), isFalse);
  });

  test('sıfır enlem tek başına geçerlidir', () {
    expect(isValidCoordinate(0, 32.85), isTrue);
  });
}
