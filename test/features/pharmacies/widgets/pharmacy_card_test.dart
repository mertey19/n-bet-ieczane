import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/pharmacies/domain/entities/pharmacy.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/widgets/pharmacy_card.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final pharmacy = fakePharmacy(
    dutyStart: DateTime(2026, 7, 30),
    dutyEnd: DateTime(2026, 7, 31),
  );
  final onDutyNow = DateTime(2026, 7, 30, 22);

  Widget buildCard({double? distanceMeters}) {
    return Scaffold(
      body: PharmacyCard(
        item: PharmacyWithDistance(
          pharmacy: pharmacy,
          distanceMeters: distanceMeters,
        ),
        now: onDutyNow,
      ),
    );
  }

  testWidgets('eczane bilgilerini ve aksiyonları gösterir', (tester) async {
    await pumpLocalized(tester, buildCard(distanceMeters: 850));

    expect(find.text('Test Demo Eczanesi'), findsOneWidget);
    expect(find.text('Nöbetçi'), findsOneWidget);
    expect(find.text('~850 m'), findsOneWidget);
    expect(find.text('0850 555 10 40'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget);
    expect(find.text('Yol tarifi'), findsOneWidget);
    expect(find.byTooltip('Haritada göster'), findsOneWidget);
    expect(find.textContaining('Nöbet saatleri'), findsOneWidget);
  });

  testWidgets('konum yokken mesafe rozeti gizlenir', (tester) async {
    await pumpLocalized(tester, buildCard());
    expect(find.textContaining('~'), findsNothing);
  });

  testWidgets('favori butonu ekler, geri bildirim verir ve çıkarır', (
    tester,
  ) async {
    await pumpLocalized(tester, buildCard(distanceMeters: 850));

    expect(find.byTooltip('Favorilere ekle'), findsOneWidget);

    await tester.tap(find.byTooltip('Favorilere ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Favorilere eklendi'), findsOneWidget);
    expect(find.byTooltip('Favorilerden çıkar'), findsOneWidget);

    await tester.tap(find.byTooltip('Favorilerden çıkar'));
    await tester.pumpAndSettle();
    expect(find.text('Favorilerden çıkarıldı'), findsOneWidget);
    expect(find.byTooltip('Favorilere ekle'), findsOneWidget);
  });

  testWidgets('nöbet henüz başlamadıysa başlangıç saati gösterilir', (
    tester,
  ) async {
    final upcoming = fakePharmacy(
      dutyStart: DateTime(2026, 7, 30, 18),
      dutyEnd: DateTime(2026, 7, 31, 8, 30),
    );
    await pumpLocalized(
      tester,
      Scaffold(
        body: PharmacyCard(
          item: PharmacyWithDistance(pharmacy: upcoming),
          now: DateTime(2026, 7, 30, 12),
        ),
      ),
    );
    expect(find.text('Nöbet başlangıcı: 18:00'), findsOneWidget);
  });
}
