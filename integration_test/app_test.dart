import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nobetci_eczanem/app/app.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/services/preferences.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/pharmacy_duty_data_source.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_duty_model.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/providers/pharmacy_providers.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/widgets/pharmacy_map_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Testlerde ağa çıkmadan şeffaf karo döndüren sağlayıcı. Gerçek karo
/// indirmeleri, test bitiminde iptal edilen bağlantı hatalarına yol açar.
class _TransparentTileProvider extends TileProvider {
  _TransparentTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

/// Çevrimdışı senaryosu için her çağrıda ağ hatası fırlatan kaynak.
class _FailingDutyDataSource implements PharmacyDutyDataSource {
  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    throw const NetworkException('integration test: ağ yok');
  }
}

/// Uçtan uca kritik akışlar. Gerçek cihaz/emülatörde çalıştırın:
///   flutter test integration_test
///
/// Mock veri kaynağı kullanılır; ağ veya konum izni gerektirmez.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Skeleton animasyonları sürekli çalıştığı için pumpAndSettle yerine
  /// hedef widget görünene dek adım adım pump edilir.
  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('Widget bulunamadı: $finder');
  }

  Future<SharedPreferences> preparePrefs({
    bool onboardingCompleted = true,
    Map<String, Object> extra = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      if (onboardingCompleted) 'onboarding.completed': true,
      if (onboardingCompleted)
        'region.selected': jsonEncode({
          'city': 'Ankara',
          'district': null,
          'source': 'manual',
        }),
      ...extra,
    });
    await initializeDateFormatting('tr');
    return SharedPreferences.getInstance();
  }

  Future<void> pumpApp(
    WidgetTester tester,
    SharedPreferences prefs, {
    List<Override> extraOverrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          mapTileProviderFactoryProvider.overrideWithValue(
            _TransparentTileProvider.new,
          ),
          ...extraOverrides,
        ],
        // Emülatörün sistem dili ne olursa olsun testler Türkçe metin arar.
        child: const NobetciEczanemApp(locale: Locale('tr')),
      ),
    );
  }

  Future<void> launchApp(WidgetTester tester) async {
    await pumpApp(tester, await preparePrefs());
  }

  testWidgets('uygulama açılır ve mock eczane listesi yüklenir', (
    tester,
  ) async {
    await launchApp(tester);

    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
    expect(find.text('Demo veri'), findsOneWidget);
    expect(find.text('Gece Acil Modu'), findsOneWidget);
  });

  testWidgets('Gece Acil Modu açılır ve kapanır', (tester) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    await tester.tap(find.text('Gece Acil Modu'));
    await pumpUntilFound(tester, find.text('ARA'));
    expect(find.text('YOL TARİFİ'), findsWidgets);

    await tester.tap(find.byTooltip('Kapat'));
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
  });

  testWidgets('detay ekranı açılır ve favoriye eklenir', (tester) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    await tester.tap(find.text('Anadolu Demo Eczanesi'));
    await pumpUntilFound(tester, find.text('Nöbet saatleri'));
    // Sayfa geçiş animasyonu bitene dek alt rota onstage kalır; detaydaki
    // tekil butonu doğrulamadan önce geçişin tamamlanmasını bekle.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Yol tarifi'), findsOneWidget);

    await tester.tap(find.byTooltip('Favorilere ekle'));
    await pumpUntilFound(tester, find.text('Favorilere eklendi'));

    await tester.tap(find.byType(BackButton));
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    await tester.tap(find.text('Favoriler'));
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
  });

  testWidgets('harita sekmesine geçilir', (tester) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    await tester.tap(find.text('Harita'));
    await pumpUntilFound(tester, find.byTooltip('Konumuma git'));
  });

  testWidgets('şehir değiştirilince liste yeni şehirle yüklenir', (
    tester,
  ) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    await tester.tap(find.text('Ankara'));
    await pumpUntilFound(tester, find.text('Şehir seçin'));

    await tester.enterText(find.byType(TextField).last, 'İzmir');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('İzmir').last);
    await pumpUntilFound(tester, find.text('Tüm ilçeler'));
    await tester.tap(find.text('Tüm ilçeler'));

    await pumpUntilFound(tester, find.text('İzmir'));
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
  });

  testWidgets('onboarding: şehir seçerek devam edilir (konum izni gerekmez)', (
    tester,
  ) async {
    final prefs = await preparePrefs(onboardingCompleted: false);
    await pumpApp(tester, prefs);

    await pumpUntilFound(tester, find.text('Şehir seçerek devam et'));
    expect(find.text('Konumumla devam et'), findsOneWidget);

    await tester.tap(find.text('Şehir seçerek devam et'));
    await pumpUntilFound(tester, find.text('Şehir seçin'));

    await tester.enterText(find.byType(TextField).last, 'Ankara');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Ankara').last);
    await pumpUntilFound(tester, find.text('Tüm ilçeler'));
    await tester.tap(find.text('Tüm ilçeler'));

    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
  });

  testWidgets('arama ve filtreleme çalışır', (tester) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    // Arama (debounce 300 ms).
    await tester.enterText(find.byType(TextField).first, 'Merkez');
    await pumpUntilFound(tester, find.text('Merkez Demo Eczanesi'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Anadolu Demo Eczanesi'), findsNothing);

    // Aramayı temizle.
    await tester.tap(find.byTooltip('Aramayı temizle'));
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    // Filtre çipleri yatay listede ekran dışında kalabilir; sola kaydır.
    await tester.drag(find.text('En yakın'), const Offset(-400, 0));
    await tester.pump(const Duration(milliseconds: 200));

    // "Doğrulanmış" filtresi: doğrulanmamış kayıtlar gizlenir.
    await tester.tap(find.text('Doğrulanmış'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Çınar Demo Eczanesi'), findsNothing);
    expect(find.text('Anadolu Demo Eczanesi'), findsOneWidget);

    await tester.tap(find.text('Doğrulanmış'));
    await pumpUntilFound(tester, find.text('Çınar Demo Eczanesi'));
  });

  testWidgets('bilgi hatası raporu oluşturulur', (tester) async {
    await launchApp(tester);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    await tester.tap(find.text('Anadolu Demo Eczanesi'));
    await pumpUntilFound(tester, find.text('Nöbet saatleri'));

    await tester.scrollUntilVisible(
      find.text('Bilgi hatası bildir'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Bilgi hatası bildir'));
    await pumpUntilFound(tester, find.text('Telefon numarası yanlış'));

    await tester.tap(find.text('Telefon numarası yanlış'));
    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Raporu gönder'));
    await pumpUntilFound(
      tester,
      find.text('Teşekkürler, bildiriminiz alındı.'),
    );
  });

  testWidgets('favoriler uygulama yeniden başlatıldığında korunur', (
    tester,
  ) async {
    final prefs = await preparePrefs();
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));

    // İlk karttan favoriye ekle.
    await tester.tap(find.byTooltip('Favorilere ekle').first);
    await pumpUntilFound(tester, find.text('Favorilere eklendi'));

    // Uygulamayı "kapatıp" aynı kalıcı depoyla yeniden başlat.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    await tester.tap(find.text('Favoriler'));
    await pumpUntilFound(tester, find.text('Anadolu Demo Eczanesi'));
  });

  testWidgets('çevrimdışı: eski önbellek uyarıyla gösterilir', (tester) async {
    // 3 saat önce kaydedilmiş önbellek + her istekte ağ hatası.
    final staleSavedAt = DateTime.now().subtract(const Duration(hours: 3));
    final cachedModel = {
      'id': 'cache-1',
      'name': 'Önbellek Demo Eczanesi',
      'phone': '0850 555 99 99',
      'address': 'Demo Mah. Önbellek Sok. No: 1, Çankaya / Ankara',
      'city': 'Ankara',
      'district': 'Çankaya',
      'latitude': 39.93,
      'longitude': 32.86,
      'source': 'mock',
      'is_verified': true,
      'duty_start': staleSavedAt
          .subtract(const Duration(hours: 1))
          .toIso8601String(),
      'duty_end': staleSavedAt.add(const Duration(hours: 24)).toIso8601String(),
    };
    final prefs = await preparePrefs(
      extra: {
        'cache.duty.ankara.all': jsonEncode({
          'savedAt': staleSavedAt.toIso8601String(),
          'data': [cachedModel],
        }),
      },
    );
    await pumpApp(
      tester,
      prefs,
      extraOverrides: [
        pharmacyDutyDataSourceProvider.overrideWithValue(
          _FailingDutyDataSource(),
        ),
      ],
    );

    await pumpUntilFound(tester, find.text('Önbellek Demo Eczanesi'));
    expect(find.textContaining('Bu liste güncel olmayabilir'), findsOneWidget);
  });
}
