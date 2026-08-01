import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/services/launcher_service.dart';

void main() {
  group('buildDirectionUris — koordinat öncelikli', () {
    test('Android: geo şeması + Google Maps web yedeği', () {
      final uris = buildDirectionUris(
        latitude: 39.92,
        longitude: 32.85,
        label: 'Merkez Demo Eczanesi',
        address: 'Demo Mah. No:1',
        platform: TargetPlatform.android,
      );
      expect(uris, hasLength(2));
      expect(uris.first.scheme, 'geo');
      expect(uris.first.toString(), contains('39.92,32.85'));
      expect(uris.first.toString(), contains('Merkez%20Demo%20Eczanesi'));
      expect(uris.last.host, 'www.google.com');
      expect(uris.last.toString(), contains('destination=39.92,32.85'));
    });

    test('iOS: Apple Haritalar + Google Maps web yedeği', () {
      final uris = buildDirectionUris(
        latitude: 39.92,
        longitude: 32.85,
        platform: TargetPlatform.iOS,
      );
      expect(uris.first.host, 'maps.apple.com');
      expect(uris.first.queryParameters['daddr'], '39.92,32.85');
      expect(uris.last.host, 'www.google.com');
    });
  });

  group('buildDirectionUris — adres fallback', () {
    test('geçersiz koordinatta encode edilmiş adres kullanılır', () {
      final uris = buildDirectionUris(
        latitude: 0,
        longitude: 0,
        address: 'Örnek Mah. Çınar Cad. No:5, Çankaya/Ankara',
        platform: TargetPlatform.android,
      );
      expect(uris, hasLength(2));
      expect(uris.first.scheme, 'geo');
      // Türkçe karakterler ve boşluklar encode edilmiş olmalı.
      expect(uris.first.toString(), isNot(contains(' ')));
      expect(
        uris.last.toString(),
        contains('query=%C3%96rnek%20Mah.%20%C3%87%C4%B1nar'),
      );
    });

    test('koordinat da adres de yoksa boş liste döner', () {
      final uris = buildDirectionUris(
        latitude: 0,
        longitude: 0,
        address: '  ',
        platform: TargetPlatform.android,
      );
      expect(uris, isEmpty);
    });
  });
}
