import '../../../../core/utils/distance_utils.dart';
import '../../../../core/utils/geo_utils.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../../../location/domain/entities/user_location.dart';
import '../entities/pharmacy.dart';

/// Liste sıralama seçenekleri.
enum PharmacySortMode { distance, name, dutyEnd }

/// Liste filtre seçenekleri; sıralamadan bağımsız uygulanır.
class PharmacyListFilters {
  const PharmacyListFilters({
    this.onlyVerified = false,
    this.onlyFresh = false,
    this.onlyFavorites = false,
  });

  /// Yalnızca kaynağında doğrulanmış kayıtlar.
  final bool onlyVerified;

  /// Yalnızca son doğrulaması yeterince yeni olan kayıtlar.
  final bool onlyFresh;

  /// Yalnızca favorilere eklenmiş eczaneler.
  final bool onlyFavorites;

  bool get isActive => onlyVerified || onlyFresh || onlyFavorites;

  PharmacyListFilters copyWith({
    bool? onlyVerified,
    bool? onlyFresh,
    bool? onlyFavorites,
  }) {
    return PharmacyListFilters(
      onlyVerified: onlyVerified ?? this.onlyVerified,
      onlyFresh: onlyFresh ?? this.onlyFresh,
      onlyFavorites: onlyFavorites ?? this.onlyFavorites,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PharmacyListFilters &&
      other.onlyVerified == onlyVerified &&
      other.onlyFresh == onlyFresh &&
      other.onlyFavorites == onlyFavorites;

  @override
  int get hashCode => Object.hash(onlyVerified, onlyFresh, onlyFavorites);
}

/// Kullanıcı konumu biliniyorsa her eczaneye kuş uçuşu mesafe ekler.
///
/// Geçersiz koordinatlı kayıtlar için mesafe hesaplanmaz (`null` kalır);
/// bu kayıtlar mesafe sıralamasında sona düşer.
List<PharmacyWithDistance> attachDistances(
  List<Pharmacy> pharmacies,
  UserLocation? location,
) {
  return [
    for (final pharmacy in pharmacies)
      PharmacyWithDistance(
        pharmacy: pharmacy,
        distanceMeters:
            location == null ||
                !isValidCoordinate(
                  pharmacy.location.latitude,
                  pharmacy.location.longitude,
                )
            ? null
            : haversineDistanceMeters(
                startLatitude: location.latitude,
                startLongitude: location.longitude,
                endLatitude: pharmacy.location.latitude,
                endLongitude: pharmacy.location.longitude,
              ),
      ),
  ];
}

/// Listeyi seçilen ölçüte göre sıralar. Mesafe modunda mesafesi
/// bilinmeyenler sona atılır; eşitlik durumunda ada göre sıralanır.
List<PharmacyWithDistance> sortPharmacies(
  List<PharmacyWithDistance> items,
  PharmacySortMode mode,
) {
  final sorted = [...items];
  int byName(PharmacyWithDistance a, PharmacyWithDistance b) =>
      compareTr(a.pharmacy.name, b.pharmacy.name);

  switch (mode) {
    case PharmacySortMode.distance:
      sorted.sort((a, b) {
        final distanceA = a.distanceMeters;
        final distanceB = b.distanceMeters;
        if (distanceA == null && distanceB == null) return byName(a, b);
        if (distanceA == null) return 1;
        if (distanceB == null) return -1;
        final result = distanceA.compareTo(distanceB);
        return result != 0 ? result : byName(a, b);
      });
    case PharmacySortMode.name:
      sorted.sort(byName);
    case PharmacySortMode.dutyEnd:
      sorted.sort((a, b) {
        final result = a.pharmacy.duty.end.compareTo(b.pharmacy.duty.end);
        return result != 0 ? result : byName(a, b);
      });
  }
  return sorted;
}

/// İlçe ve serbest metin araması uygular (Türkçe harf duyarlı).
///
/// Arama şu alanlarda yapılır: eczane adı, il, ilçe, adres (mahalle dahil)
/// ve telefon (rakam bazlı karşılaştırma).
List<PharmacyWithDistance> filterPharmacies(
  List<PharmacyWithDistance> items, {
  String? district,
  String? query,
}) {
  final trimmedQuery = query?.trim() ?? '';
  final queryDigits = trimmedQuery.replaceAll(RegExp(r'[^0-9]'), '');

  bool matchesQuery(Pharmacy pharmacy) {
    if (trimmedQuery.isEmpty) return true;
    if (containsTr(pharmacy.name, trimmedQuery) ||
        containsTr(pharmacy.city, trimmedQuery) ||
        containsTr(pharmacy.district, trimmedQuery) ||
        containsTr(pharmacy.address, trimmedQuery)) {
      return true;
    }
    return queryDigits.length >= 3 &&
        normalizePhoneNumber(pharmacy.phone).contains(queryDigits);
  }

  return [
    for (final item in items)
      if ((district == null ||
              toLowerCaseTr(item.pharmacy.district) ==
                  toLowerCaseTr(district)) &&
          matchesQuery(item.pharmacy))
        item,
  ];
}

/// Doğrulanmış / güncel / favori filtrelerini uygular.
List<PharmacyWithDistance> applyListFilters(
  List<PharmacyWithDistance> items,
  PharmacyListFilters filters, {
  Set<String> favoriteIds = const {},
  required DateTime now,
  required Duration verificationMaxAge,
}) {
  if (!filters.isActive) return items;
  return [
    for (final item in items)
      if ((!filters.onlyVerified || item.pharmacy.isVerified) &&
          (!filters.onlyFresh ||
              (item.pharmacy.lastVerifiedAt != null &&
                  now.difference(item.pharmacy.lastVerifiedAt!) <=
                      verificationMaxAge)) &&
          (!filters.onlyFavorites || favoriteIds.contains(item.pharmacy.id)))
        item,
  ];
}
