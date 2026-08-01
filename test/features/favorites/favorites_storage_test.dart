import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/favorites/data/favorites_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> modelJson(String id) => {
  'id': id,
  'name': 'Favori Demo Eczanesi $id',
  'phone': '0850 555 10 40',
  'address': 'Demo Mah. No: 1',
  'city': 'Ankara',
  'district': 'Çankaya',
  'latitude': 39.9,
  'longitude': 32.8,
  'source': 'mock',
  'is_verified': true,
  'duty_start': '2026-07-30T00:00:00.000',
  'duty_end': '2026-07-31T00:00:00.000',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v1 kayıtları ilk okumada v2 zarfına taşınır', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v1': jsonEncode([modelJson('a'), modelJson('b')]),
    });
    final prefs = await SharedPreferences.getInstance();
    final source = FavoritesLocalDataSource(prefs);

    final models = source.readAll();
    expect(models, hasLength(2));

    // Migration sonrası: v1 anahtarı silinir, v2 zarfı yazılır.
    expect(prefs.getString('favorites.v1'), isNull);
    final envelope =
        jsonDecode(prefs.getString('favorites.v2')!) as Map<String, dynamic>;
    expect(envelope['version'], FavoritesLocalDataSource.storageVersion);
    expect(envelope['items'], hasLength(2));
  });

  test('bozuk tek kayıt diğer favorileri düşürmez', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v2': jsonEncode({
        'version': 2,
        'items': [
          modelJson('a'),
          {'id': 'bozuk'}, // zorunlu alanları eksik
          modelJson('c'),
        ],
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final source = FavoritesLocalDataSource(prefs);

    final models = source.readAll();
    expect(models.map((model) => model.id), ['a', 'c']);
  });

  test('tamamen bozuk depo boş liste döner, çökmez', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v2': 'gecersiz json {{',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(FavoritesLocalDataSource(prefs).readAll(), isEmpty);
  });

  test('yazma/okuma gidiş dönüşü kayıpsızdır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final source = FavoritesLocalDataSource(prefs);

    final initial = source.readAll();
    expect(initial, isEmpty);

    final models = FavoritesLocalDataSource(prefs).readAll();
    expect(models, isEmpty);
  });
}
