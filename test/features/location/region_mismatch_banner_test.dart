import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/network/connectivity_providers.dart';
import 'package:nobetci_eczanem/features/location/presentation/providers/location_providers.dart';
import 'package:nobetci_eczanem/features/pharmacies/presentation/widgets/nearby_header.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets(
    'konum ile seçili bölge uyuşmuyorsa banner ve konuma dön aksiyonu görünür',
    (tester) async {
      await pumpLocalized(
        tester,
        const Scaffold(body: NearbyHeader()),
        overrides: [
          isOnlineProvider.overrideWithValue(true),
          regionMismatchProvider.overrideWithValue(
            const RegionMismatch(city: 'Edirne', distanceMeters: 350000),
          ),
        ],
      );

      expect(find.textContaining('uzakta'), findsOneWidget);
      expect(find.textContaining('350 km'), findsOneWidget);
      expect(find.text('Konumuma dön'), findsOneWidget);
    },
  );

  testWidgets('uyuşmazlık yoksa banner görünmez', (tester) async {
    await pumpLocalized(
      tester,
      const Scaffold(body: NearbyHeader()),
      overrides: [
        isOnlineProvider.overrideWithValue(true),
        regionMismatchProvider.overrideWithValue(null),
      ],
    );
    expect(find.text('Konumuma dön'), findsNothing);
  });
}
