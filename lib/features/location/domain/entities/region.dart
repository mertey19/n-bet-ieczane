/// Bir il ve ilçeleri; il merkezinin yaklaşık koordinatı ile birlikte.
class Province {
  const Province({
    required this.name,
    required this.plateCode,
    required this.latitude,
    required this.longitude,
    this.districts = const ['Merkez'],
  });

  final String name;
  final int plateCode;

  /// İl merkezinin yaklaşık koordinatı. Kesin konum değildir; en yakın il
  /// tespiti ve harita merkezi için kullanılır.
  final double latitude;
  final double longitude;
  final List<String> districts;
}

/// Bölge seçiminin kaynağı.
enum RegionSource { gps, manual }

/// Kullanıcının etkin şehir/ilçe seçimi.
class RegionSelection {
  const RegionSelection({
    required this.city,
    this.district,
    required this.source,
  });

  final String city;

  /// `null` ise tüm ilçeler gösterilir.
  final String? district;
  final RegionSource source;

  RegionSelection copyWith({
    String? city,
    String? Function()? district,
    RegionSource? source,
  }) {
    return RegionSelection(
      city: city ?? this.city,
      district: district == null ? this.district : district(),
      source: source ?? this.source,
    );
  }

  Map<String, Object?> toJson() => {
    'city': city,
    'district': district,
    'source': source.name,
  };

  factory RegionSelection.fromJson(Map<String, dynamic> json) {
    return RegionSelection(
      city: json['city'] as String,
      district: json['district'] as String?,
      source: RegionSource.values.firstWhere(
        (value) => value.name == json['source'],
        orElse: () => RegionSource.manual,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RegionSelection &&
      other.city == city &&
      other.district == district &&
      other.source == source;

  @override
  int get hashCode => Object.hash(city, district, source);

  @override
  String toString() => 'RegionSelection($city, $district, ${source.name})';
}
