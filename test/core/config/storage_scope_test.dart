import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/config/app_config.dart';
import 'package:nobetci_eczanem/core/services/local_cache_service.dart';
import 'package:nobetci_eczanem/features/favorites/data/favorites_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> modelJson(String id) => {
  'id': id,
  'name': 'Scope Demo Eczanesi $id',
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

/// Ortam bazlı yerel depolama ayrımı: staging favorileri/önbelleği,
/// production anahtarlarını ASLA paylaşmaz (görev 8 gereksinimi).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kapsam ortamla tutarlı: staging önekli, diğerleri boş', () {
    // Ortama duyarlı test: varsayılan zincirde boş kapsam; RC zinciri aynı
    // testleri --dart-define=APP_ENV=staging ile de koşar ve önek zorunludur.
    if (AppConfig.isStaging) {
      expect(AppConfig.storageScope, 'staging.');
      expect(AppConfig.appDisplayName, '${AppConfig.appName} (Staging)');
    } else {
      expect(AppConfig.storageScope, '');
      expect(AppConfig.appDisplayName, AppConfig.appName);
    }
  });

  test('staging kapsamı favorileri production anahtarından ayırır', () async {
    SharedPreferences.setMockInitialValues({
      // Production favorisi mevcut.
      'favorites.v2': jsonEncode({
        'version': 2,
        'items': [modelJson('prod-1')],
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    final production = FavoritesLocalDataSource(prefs, storageScope: '');
    final staging = FavoritesLocalDataSource(prefs, storageScope: 'staging.');

    // Staging, production favorisini GÖRMEZ.
    expect(staging.readAll(), isEmpty);
    expect(production.readAll().map((m) => m.id), ['prod-1']);

    // Staging yazımı production anahtarına dokunmaz.
    await staging.writeAll(production.readAll());
    expect(prefs.getString('staging.favorites.v2'), isNotNull);
    final productionEnvelope =
        jsonDecode(prefs.getString('favorites.v2')!) as Map<String, dynamic>;
    expect(productionEnvelope['items'], hasLength(1));
  });

  test('staging kapsamı v1 migration anahtarını da ayırır', () async {
    SharedPreferences.setMockInitialValues({
      // Yalnızca production'da eski v1 verisi var.
      'favorites.v1': jsonEncode([modelJson('legacy')]),
    });
    final prefs = await SharedPreferences.getInstance();

    final staging = FavoritesLocalDataSource(prefs, storageScope: 'staging.');
    // Staging, production'ın v1 verisini taşımaz ve SİLMEZ.
    expect(staging.readAll(), isEmpty);
    expect(prefs.getString('favorites.v1'), isNotNull);
  });

  test('staging önbelleği production önbelleğinden ayrıdır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final production = LocalCacheService(prefs, storageScope: '');
    final staging = LocalCacheService(prefs, storageScope: 'staging.');

    await production.writeJson('duty.ankara.all', ['prod']);
    await staging.writeJson('duty.ankara.all', ['staging']);

    expect(production.readJson('duty.ankara.all', (raw) => raw)!.data, [
      'prod',
    ]);
    expect(staging.readJson('duty.ankara.all', (raw) => raw)!.data, [
      'staging',
    ]);

    // Staging temizliği production önbelleğine dokunmaz.
    await staging.clear();
    expect(staging.readJson('duty.ankara.all', (raw) => raw), isNull);
    expect(production.readJson('duty.ankara.all', (raw) => raw), isNotNull);
  });
}
