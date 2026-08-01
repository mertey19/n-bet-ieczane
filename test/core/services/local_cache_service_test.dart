import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/services/local_cache_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCacheService cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = LocalCacheService(await SharedPreferences.getInstance());
  });

  test('yazılan JSON zaman damgasıyla geri okunur', () async {
    final savedAt = DateTime(2026, 7, 30, 12);
    await cache.writeJson('key', {'value': 42}, now: savedAt);

    final entry = cache.readJson<int>(
      'key',
      (raw) => (raw as Map<String, dynamic>)['value'] as int,
    );
    expect(entry, isNotNull);
    expect(entry!.data, 42);
    expect(entry.savedAt, savedAt);
  });

  test('olmayan anahtar null döner', () {
    expect(cache.readJson<Object>('yok', (raw) => raw), isNull);
  });

  test('bozuk kayıt sessizce temizlenir', () async {
    SharedPreferences.setMockInitialValues({'cache.bozuk': 'gecersiz json'});
    cache = LocalCacheService(await SharedPreferences.getInstance());
    expect(cache.readJson<Object>('bozuk', (raw) => raw), isNull);
    expect(cache.readJson<Object>('bozuk', (raw) => raw), isNull);
  });

  test('clear yalnızca önbellek anahtarlarını siler', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding.completed', true);
    await cache.writeJson('duty.ankara.all', const [1, 2, 3]);

    await cache.clear();

    expect(cache.readJson<Object>('duty.ankara.all', (raw) => raw), isNull);
    expect(prefs.getBool('onboarding.completed'), isTrue);
  });

  group('CacheEntry.isStale', () {
    final entry = CacheEntry(data: 1, savedAt: DateTime(2026, 7, 30, 12));

    test('TTL içinde taze kabul edilir', () {
      expect(
        entry.isStale(
          const Duration(minutes: 30),
          now: DateTime(2026, 7, 30, 12, 29),
        ),
        isFalse,
      );
    });

    test('TTL aşılınca bayat kabul edilir', () {
      expect(
        entry.isStale(
          const Duration(minutes: 30),
          now: DateTime(2026, 7, 30, 12, 31),
        ),
        isTrue,
      );
    });
  });
}
