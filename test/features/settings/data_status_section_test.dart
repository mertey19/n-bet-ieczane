import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/config/app_config.dart';
import 'package:nobetci_eczanem/features/settings/presentation/widgets/data_status_section.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('veri yokken durum bölümü güvenli render olur', (tester) async {
    // Bölge seçilmediği için dutyPharmaciesProvider hata durumundadır;
    // ekran çökmez, "veri yok" + son hata satırı gösterilir.
    await pumpLocalized(
      tester,
      const Scaffold(body: SingleChildScrollView(child: DataStatusSection())),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Veri Durumu'.toUpperCase()), findsNothing);
    expect(find.text('Aktif veri kaynağı'), findsOneWidget);
    expect(find.text('Demo veri (kurgusal)'), findsOneWidget);
    expect(find.text('Henüz veri yüklenmedi'), findsWidgets);
    expect(find.text('Son hata'), findsOneWidget);
    expect(find.text('Şimdi yenile'), findsOneWidget);
  });

  testWidgets('yenile butonu duty listesini tetikler (dokunulabilir)', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      const Scaffold(body: SingleChildScrollView(child: DataStatusSection())),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.ensureVisible(find.text('Şimdi yenile'));
    await tester.tap(find.text('Şimdi yenile'));
    await tester.pump(const Duration(milliseconds: 50));
    // Bölge yokken yenileme hata durumuna döner; ekran çökmemelidir.
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('development ortamında teknik detay paneli mevcut', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      const Scaffold(body: SingleChildScrollView(child: DataStatusSection())),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Teknik detaylar (geliştirme)'), findsOneWidget);
  });

  testWidgets('staging rozeti yalnızca staging ortamında görünür', (
    tester,
  ) async {
    // Ortama duyarlı test: varsayılan zincirde (development) rozet YOK;
    // `flutter test --dart-define=APP_ENV=staging` ile çalıştırıldığında
    // rozet ve staging uyarısı zorunludur.
    await pumpLocalized(
      tester,
      const Scaffold(body: SingleChildScrollView(child: DataStatusSection())),
    );
    await tester.pump(const Duration(milliseconds: 100));

    if (AppConfig.isStaging) {
      expect(find.text('Staging'), findsOneWidget);
      expect(find.text('Ortam'), findsOneWidget);
      expect(AppConfig.storageScope, 'staging.');
      expect(AppConfig.appDisplayName, contains('Staging'));
    } else {
      expect(find.text('Staging'), findsNothing);
      expect(AppConfig.storageScope, '');
    }
  });
}
