import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/network/dio_client.dart';

void main() {
  test('HTTP durum kodları doğru hata türlerine eşlenir', () {
    expect(mapHttpStatus(401), isA<UnauthorizedException>());
    expect(mapHttpStatus(403), isA<UnauthorizedException>());
    expect(mapHttpStatus(404), isA<NotFoundException>());
    expect(mapHttpStatus(409), isA<ConflictException>());
    expect(mapHttpStatus(422), isA<ValidationRejectedException>());
    expect(mapHttpStatus(429), isA<RateLimitedException>());
    expect(mapHttpStatus(500), isA<ServerException>());
    expect(mapHttpStatus(503), isA<ServerException>());
    expect(mapHttpStatus(null), isA<ServerException>());
  });

  test('teknik ayrıntı details alanında taşınır, tür mesajı belirler', () {
    final error = mapHttpStatus(429, '{"error":"cok teknik bir govde"}');
    expect(error, isA<RateLimitedException>());
    expect(error.details, contains('teknik'));
  });
}
