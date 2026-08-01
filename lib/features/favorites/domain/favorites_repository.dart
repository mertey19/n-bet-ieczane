import '../../pharmacies/domain/entities/pharmacy.dart';

/// Favori eczane erişim sözleşmesi.
abstract class FavoritesRepository {
  List<Pharmacy> getAll();

  Future<void> save(Pharmacy pharmacy);

  Future<void> remove(String pharmacyId);
}
