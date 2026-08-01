import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:nobetci_eczanem/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/models/pharmacy_mapper.dart';
import 'package:nobetci_eczanem/features/pharmacies/domain/entities/pharmacy.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

String _favoritesEnvelope(Pharmacy pharmacy) => jsonEncode({
  'version': 2,
  'items': [pharmacy.toModel().toJson()],
});

void main() {
  testWidgets('listede olmayan favori "artık listelenmiyor" uyarısı alır', (
    tester,
  ) async {
    final favorite = fakePharmacy(id: 'fav-1', name: 'Kayıp Demo Eczanesi');
    await pumpLocalized(
      tester,
      const FavoritesScreen(),
      prefsValues: {'favorites.v2': _favoritesEnvelope(favorite)},
      overrides: [
        unlistedFavoriteIdsProvider.overrideWithValue(const {'fav-1'}),
      ],
    );

    expect(find.text('Kayıp Demo Eczanesi'), findsOneWidget);
    expect(
      find.text('Bu eczane güncel nöbet listesinde yer almıyor.'),
      findsOneWidget,
    );
  });

  testWidgets('listelenen favoriler uyarı almaz', (tester) async {
    final favorite = fakePharmacy(id: 'fav-2', name: 'Aktif Demo Eczanesi');
    await pumpLocalized(
      tester,
      const FavoritesScreen(),
      prefsValues: {'favorites.v2': _favoritesEnvelope(favorite)},
      overrides: [unlistedFavoriteIdsProvider.overrideWithValue(const {})],
    );

    expect(find.text('Aktif Demo Eczanesi'), findsOneWidget);
    expect(
      find.text('Bu eczane güncel nöbet listesinde yer almıyor.'),
      findsNothing,
    );
  });
}
