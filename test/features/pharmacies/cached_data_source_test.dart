import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/services/local_cache_service.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/cached_pharmacy_duty_data_source.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/pharmacy_duty_data_source.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_duty_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Çağrı sayan ve istenirse hata fırlatan sahte kaynak.
class _FakeSource implements PharmacyDutyDataSource {
  _FakeSource(this.models);

  final List<PharmacyDutyModel> models;
  int callCount = 0;
  bool shouldFail = false;

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    callCount++;
    if (shouldFail) throw const NetworkException('test');
    return models;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final model = PharmacyDutyModel(
    id: 'p1',
    name: 'Merkez Demo Eczanesi',
    phone: '0850 555 10 40',
    address: 'Demo Mah. No: 1',
    city: 'Ankara',
    district: 'Çankaya',
    latitude: 39.9,
    longitude: 32.8,
    source: 'test',
    dutyStart: DateTime(2026, 7, 30),
    dutyEnd: DateTime(2026, 7, 31),
  );

  late _FakeSource inner;
  late CachedPharmacyDutyDataSource cached;
  var now = DateTime(2026, 7, 30, 12);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    inner = _FakeSource([model]);
    now = DateTime(2026, 7, 30, 12);
    cached = CachedPharmacyDutyDataSource(
      inner: inner,
      cache: LocalCacheService(await SharedPreferences.getInstance()),
      ttl: const Duration(minutes: 30),
      clock: () => now,
    );
  });

  test('ilk çağrı kaynaktan gelir ve önbelleğe yazılır', () async {
    final result = await cached.fetch(city: 'Ankara');
    expect(result.fromCache, isFalse);
    expect(result.models.single.id, 'p1');
    expect(inner.callCount, 1);
  });

  test('taze önbellek varken ağa çıkılmaz', () async {
    await cached.fetch(city: 'Ankara');
    now = now.add(const Duration(minutes: 10));

    final result = await cached.fetch(city: 'Ankara');
    expect(result.fromCache, isTrue);
    expect(result.isStale, isFalse);
    expect(inner.callCount, 1);
  });

  test('forceRefresh önbelleği atlar', () async {
    await cached.fetch(city: 'Ankara');
    final result = await cached.fetch(city: 'Ankara', forceRefresh: true);
    expect(result.fromCache, isFalse);
    expect(inner.callCount, 2);
  });

  test('TTL dolunca kaynak yeniden sorgulanır', () async {
    await cached.fetch(city: 'Ankara');
    now = now.add(const Duration(minutes: 31));

    final result = await cached.fetch(city: 'Ankara');
    expect(result.fromCache, isFalse);
    expect(inner.callCount, 2);
  });

  test('kaynak hatasında bayat önbellek isStale=true ile döner', () async {
    await cached.fetch(city: 'Ankara');
    now = now.add(const Duration(hours: 2));
    inner.shouldFail = true;

    final result = await cached.fetch(city: 'Ankara');
    expect(result.fromCache, isTrue);
    expect(result.isStale, isTrue);
    expect(result.models.single.id, 'p1');
  });

  test('önbellek yokken kaynak hatası iletilir', () async {
    inner.shouldFail = true;
    expect(
      () => cached.fetch(city: 'Ankara'),
      throwsA(isA<NetworkException>()),
    );
  });

  test('şehir/ilçe kombinasyonları ayrı önbelleklenir', () async {
    await cached.fetch(city: 'Ankara');
    await cached.fetch(city: 'Ankara', district: 'Çankaya');
    expect(inner.callCount, 2);

    final all = await cached.fetch(city: 'Ankara');
    final district = await cached.fetch(city: 'Ankara', district: 'Çankaya');
    expect(all.fromCache, isTrue);
    expect(district.fromCache, isTrue);
    expect(inner.callCount, 2);
  });

  test('farklı veri kaynaklarının önbellekleri birbirine karışmaz', () async {
    final prefs = await SharedPreferences.getInstance();
    final cache = LocalCacheService(prefs);
    final oldSource = _FakeSource([model]);
    final newModel = model.copyWith(id: 'izmir-p1', source: 'izmir_open_api');
    final newSource = _FakeSource([newModel]);
    final oldCached = CachedPharmacyDutyDataSource(
      inner: oldSource,
      cache: cache,
      cacheNamespace: 'supabase',
      clock: () => now,
    );
    final newCached = CachedPharmacyDutyDataSource(
      inner: newSource,
      cache: cache,
      cacheNamespace: 'izmirOpenApi',
      clock: () => now,
    );

    await oldCached.fetch(city: 'İzmir');
    final result = await newCached.fetch(city: 'İzmir');

    expect(result.fromCache, isFalse);
    expect(result.models.single.id, 'izmir-p1');
    expect(newSource.callCount, 1);
  });
}
