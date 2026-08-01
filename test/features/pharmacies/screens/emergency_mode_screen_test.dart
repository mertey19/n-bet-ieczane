import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/pharmacies/domain/entities/pharmacy.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/providers/pharmacy_providers.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/screens/emergency_mode_screen.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 7, 30, 23);
  final items = [
    PharmacyWithDistance(
      pharmacy: fakePharmacy(id: 'e1', name: 'Merkez Demo Eczanesi'),
      distanceMeters: 450,
    ),
    PharmacyWithDistance(
      pharmacy: fakePharmacy(id: 'e2', name: 'Sağlık Demo Eczanesi'),
      distanceMeters: 1200,
    ),
  ];

  testWidgets(
    'en yakın eczaneleri büyük arama ve tarif butonlarıyla listeler',
    (tester) async {
      await pumpLocalized(
        tester,
        EmergencyModeScreen(now: now),
        overrides: [
          emergencyPharmaciesProvider.overrideWithValue(AsyncValue.data(items)),
        ],
      );

      expect(find.text('Gece Acil Modu'), findsOneWidget);
      expect(find.text('Merkez Demo Eczanesi'), findsOneWidget);
      expect(find.text('Sağlık Demo Eczanesi'), findsOneWidget);
      // Her kartta büyük ARA ve YOL TARİFİ butonları bulunur.
      expect(find.text('ARA'), findsNWidgets(2));
      expect(find.text('YOL TARİFİ'), findsNWidgets(2));
      expect(find.text('~450 m'), findsOneWidget);
      expect(find.text('~1,2 km'), findsOneWidget);
    },
  );

  testWidgets('sonuç yoksa yönlendirici boş durum mesajı gösterir', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      EmergencyModeScreen(now: now),
      overrides: [
        emergencyPharmaciesProvider.overrideWithValue(
          const AsyncValue.data([]),
        ),
      ],
    );

    expect(find.textContaining('nöbetçi eczane bulunamadı'), findsOneWidget);
    // Hızlı manuel bölge seçimi sunulur.
    expect(find.text('Bölgeyi değiştir'), findsOneWidget);
  });

  testWidgets(
    'büyük yazı ölçeğinde taşma olmaz ve butonlar erişilebilir kalır',
    (tester) async {
      await pumpLocalized(
        tester,
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: EmergencyModeScreen(now: now),
        ),
        overrides: [
          emergencyPharmaciesProvider.overrideWithValue(AsyncValue.data(items)),
        ],
      );

      // Overflow olsaydı test framework istisna fırlatırdı.
      expect(tester.takeException(), isNull);
      expect(find.text('ARA'), findsNWidgets(2));
      // Dokunma alanı en az 48x48 (butonlar 64 yüksekliğinde).
      final callButtonSize = tester.getSize(
        find.widgetWithText(FilledButton, 'ARA').first,
      );
      expect(callButtonSize.height, greaterThanOrEqualTo(48));
      expect(callButtonSize.width, greaterThanOrEqualTo(48));
    },
  );
}
