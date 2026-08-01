import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nobetci_eczanem/app/app.dart';
import 'package:nobetci_eczanem/core/config/app_config.dart';
import 'package:nobetci_eczanem/core/config/env.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/services/preferences.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/pharmacy_duty_data_source.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_duty_model.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/providers/pharmacy_providers.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/widgets/pharmacy_map_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// GERÇEK (staging) Supabase projesine karşı uçtan uca testler.
///
/// Varsayılan test zincirinde ÇALIŞMAZ; yalnızca gerekli ortam değerleri
/// verildiğinde çalışır:
///
///   flutter test integration_test/remote_supabase_test.dart -d `<device>` \
///     --dart-define=APP_ENV=staging \
///     --dart-define=APP_DATA_SOURCE=supabase \
///     --dart-define=SUPABASE_URL=`https://<staging-ref>.supabase.co` \
///     --dart-define=SUPABASE_ANON_KEY=`<staging-anon-key>` \
///     --dart-define=REMOTE_TEST_CITY=Ankara \
///     --dart-define=REMOTE_TEST_PHARMACY=RC_TEST_Eczanesi
///
/// Kurallar:
/// * PRODUCTION projesine karşı ÇALIŞTIRMAYIN; staging projesi ve
///   `RC_TEST_` önekli tohum verisi kullanın (bkz. tool/verify_remote_supabase.ps1).
/// * Rapor gönderimi yalnızca adı `RC_TEST_` ile başlayan eczaneye yapılır;
///   gerçek eczaneye test raporu gönderilmez.
/// * Test verisi temizliği sunucu tarafında tool/verify_remote_supabase.ps1
///   tarafından yapılır (anon istemcinin silme yetkisi yoktur; RLS gereği).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const remoteCity = String.fromEnvironment(
    'REMOTE_TEST_CITY',
    defaultValue: 'Ankara',
  );
  const expectedPharmacy = String.fromEnvironment('REMOTE_TEST_PHARMACY');
  const configured =
      Env.supabaseUrl != '' &&
      Env.supabaseAnonKey != '' &&
      Env.dataSource == 'supabase';

  // Credential verilmediyse bu dosya tek bir açıklayıcı skip üretir;
  // sahte başarı raporlanmaz.
  if (!configured) {
    test('remote supabase testleri', () {
      markTestSkipped(
        'SKIPPED_CREDENTIAL_REQUIRED: SUPABASE_URL / SUPABASE_ANON_KEY / '
        'APP_DATA_SOURCE=supabase dart-define değerleri verilmedi.',
      );
    });
    return;
  }

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('Widget bulunamadı: $finder');
  }

  Future<SharedPreferences> preparePrefs({
    Map<String, Object> extra = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'onboarding.completed': true,
      'region.selected': jsonEncode({
        'city': remoteCity,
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
        child: const NobetciEczanemApp(locale: Locale('tr')),
      ),
    );
  }

  setUpAll(() async {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  });

  testWidgets('1. yapılandırma: mock fallback kapalı, kaynak supabase', (
    tester,
  ) async {
    expect(AppConfig.dutyDataSource, DutyDataSourceKind.supabase);
    expect(AppConfig.isDemoData, isFalse);
    // Staging'de storage anahtarları production'dan ayrıdır.
    if (AppConfig.isStaging) {
      expect(AppConfig.storageScope, 'staging.');
    }
  });

  testWidgets('2. duty pharmacy RPC listesi yüklenir, demo rozeti yok', (
    tester,
  ) async {
    await pumpApp(tester, await preparePrefs());

    // Liste veya (veri yoksa) boş durum; her iki durumda da "Demo veri"
    // rozeti OLMAMALI ve hata ekranı görünmemeli.
    await pumpUntilFound(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == 'Gece Acil Modu' ||
                (widget.data?.contains('eczane bulunamadı') ?? false)),
      ),
    );
    expect(find.text('Demo veri'), findsNothing);
    if (expectedPharmacy.isNotEmpty) {
      await pumpUntilFound(tester, find.textContaining(expectedPharmacy));
    }
  });

  testWidgets('3. güncellik ve veri kaynağı bilgisi gösterilir', (
    tester,
  ) async {
    await pumpApp(tester, await preparePrefs());
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    await tester.tap(find.text('Ayarlar'));
    await pumpUntilFound(tester, find.text('Aktif veri kaynağı'));
    expect(find.text('Supabase'), findsWidgets);
    expect(find.text('Son başarılı güncelleme'), findsOneWidget);
    if (AppConfig.isStaging) {
      // Staging açıkça gösterilir; iç URL gösterilmez.
      expect(find.text('Staging'), findsWidgets);
      expect(find.textContaining('supabase.co'), findsNothing);
    }
  });

  testWidgets('4. detay ekranı açılır (tohum verisi varsa)', (tester) async {
    if (expectedPharmacy.isEmpty) {
      markTestSkipped(
        'REMOTE_TEST_PHARMACY verilmedi; detay senaryosu atlandı.',
      );
      return;
    }
    await pumpApp(tester, await preparePrefs());
    await pumpUntilFound(tester, find.textContaining(expectedPharmacy));

    await tester.tap(find.textContaining(expectedPharmacy).first);
    await pumpUntilFound(tester, find.text('Nöbet saatleri'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Yol tarifi'), findsOneWidget);
  });

  testWidgets('5. favori eklenir ve yeniden başlatmada korunur', (
    tester,
  ) async {
    if (expectedPharmacy.isEmpty) {
      markTestSkipped(
        'REMOTE_TEST_PHARMACY verilmedi; favori senaryosu atlandı.',
      );
      return;
    }
    final prefs = await preparePrefs();
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.textContaining(expectedPharmacy));

    await tester.tap(find.byTooltip('Favorilere ekle').first);
    await pumpUntilFound(tester, find.text('Favorilere eklendi'));

    // Aynı kalıcı depoyla yeniden başlat.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    await tester.tap(find.text('Favoriler'));
    await pumpUntilFound(tester, find.textContaining(expectedPharmacy));
  });

  testWidgets('6. rapor yalnızca RC_TEST_ eczanesine gönderilir', (
    tester,
  ) async {
    if (expectedPharmacy.isEmpty || !expectedPharmacy.startsWith('RC_TEST_')) {
      markTestSkipped(
        'Rapor senaryosu yalnızca RC_TEST_ önekli tohum eczanesiyle çalışır; '
        'gerçek eczaneye test raporu gönderilmez.',
      );
      return;
    }
    await pumpApp(tester, await preparePrefs());
    await pumpUntilFound(tester, find.textContaining(expectedPharmacy));

    await tester.tap(find.textContaining(expectedPharmacy).first);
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
    // Başarı veya (tekrar koşumlarında) rate limit; ikisi de backend'in
    // yanıt verdiğini kanıtlar. Sessiz başarısızlık kabul edilmez.
    await pumpUntilFound(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            ((widget.data?.contains('bildiriminiz alındı') ?? false) ||
                (widget.data?.contains('çok sık') ?? false) ||
                (widget.data?.contains('daha sonra') ?? false)),
      ),
    );
  });

  testWidgets('7. backend ulaşılamazken önbellek uyarıyla gösterilir', (
    tester,
  ) async {
    // Önce gerçek backend'den doldurulmuş taze bir önbellek oluştur.
    final prefs = await preparePrefs();
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    // Aynı depo, ama veri kaynağı her istekte ağ hatası fırlatıyor.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    await pumpApp(
      tester,
      prefs,
      extraOverrides: [
        pharmacyDutyDataSourceProvider.overrideWithValue(
          _FailingDutyDataSource(),
        ),
      ],
    );

    // Önbellekte veri varsa listeyle birlikte uyarı görünür; önbellek de
    // boşsa (staging'de hiç kayıt yoksa) açık hata durumu gösterilmelidir.
    await pumpUntilFound(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            ((widget.data == 'Gece Acil Modu') ||
                (widget.data?.contains('bağlanılamadı') ?? false) ||
                (widget.data?.contains('internet') ?? false)),
      ),
    );
    expect(find.text('Demo veri'), findsNothing);
  });

  testWidgets('8. backend geri gelince yenileme canlı veri getirir', (
    tester,
  ) async {
    final prefs = await preparePrefs();
    await pumpApp(tester, prefs);
    await pumpUntilFound(tester, find.text('Gece Acil Modu'));

    await tester.tap(find.text('Ayarlar'));
    await pumpUntilFound(tester, find.text('Şimdi yenile'));
    await tester.tap(find.text('Şimdi yenile'));
    await pumpUntilFound(tester, find.text('Canlı veri gösteriliyor'));
  });
}

/// Testlerde ağa çıkmadan şeffaf karo döndüren sağlayıcı.
class _TransparentTileProvider extends TileProvider {
  _TransparentTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

/// Backend kesintisi senaryosu için her çağrıda ağ hatası fırlatan kaynak.
class _FailingDutyDataSource implements PharmacyDutyDataSource {
  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    throw const NetworkException('remote test: backend kesintisi simülasyonu');
  }
}
