import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/preferences.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../data/location_service.dart';
import '../../data/turkey_provinces.dart';
import '../../domain/entities/region.dart';
import '../../domain/entities/user_location.dart';

/// Konum akışının arayüze yansıyan durumları.
enum LocationFlowStatus {
  idle,
  locating,
  located,
  denied,
  deniedForever,
  serviceDisabled,
  failed,
}

class LocationState {
  const LocationState({
    this.status = LocationFlowStatus.idle,
    this.location,
    this.error,
  });

  final LocationFlowStatus status;

  /// Son başarıyla alınan konum; yeni deneme başarısız olsa da korunur.
  final UserLocation? location;
  final AppException? error;

  bool get hasLocation => location != null;
  bool get isLocating => status == LocationFlowStatus.locating;
}

/// Kullanıcı konumunu yöneten controller.
///
/// Konum alınınca en yakın il bulunur ve bölge seçimi GPS kaynaklı olarak
/// güncellenir (kullanıcının elle yaptığı seçim asla ezilmez).
class LocationController extends Notifier<LocationState> {
  @override
  LocationState build() => const LocationState();

  Future<void> refresh() async {
    state = LocationState(
      status: LocationFlowStatus.locating,
      location: state.location,
    );
    try {
      final location = await ref
          .read(locationServiceProvider)
          .getCurrentPosition();
      state = LocationState(
        status: LocationFlowStatus.located,
        location: location,
      );
      final province = nearestProvince(location.latitude, location.longitude);
      ref.read(regionControllerProvider.notifier).setFromGps(province.name);
    } on LocationServiceDisabledException catch (error) {
      _fail(LocationFlowStatus.serviceDisabled, error);
    } on LocationPermissionDeniedException catch (error) {
      _fail(
        error.permanent
            ? LocationFlowStatus.deniedForever
            : LocationFlowStatus.denied,
        error,
      );
    } on AppException catch (error) {
      _fail(LocationFlowStatus.failed, error);
    }
  }

  void _fail(LocationFlowStatus status, AppException error) {
    state = LocationState(
      status: status,
      location: state.location,
      error: error,
    );
  }
}

final locationControllerProvider =
    NotifierProvider<LocationController, LocationState>(LocationController.new);

const String _regionKey = 'region.selected';
const String _recentRegionsKey = 'region.recents';

/// Etkin şehir/ilçe seçimi. `null` ise henüz bölge belirlenmemiştir.
class RegionController extends Notifier<RegionSelection?> {
  @override
  RegionSelection? build() {
    final raw = ref.read(sharedPreferencesProvider).getString(_regionKey);
    if (raw == null) return null;
    try {
      return RegionSelection.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  /// Kullanıcının elle yaptığı seçim; kalıcıdır ve son kullanılanlara eklenir.
  Future<void> selectManual(String city, String? district) async {
    final selection = RegionSelection(
      city: city,
      district: district,
      source: RegionSource.manual,
    );
    state = selection;
    await _persist(selection);
    ref.read(recentRegionsProvider.notifier).add(selection);
  }

  /// GPS'ten türetilen il; yalnızca elle seçim yoksa veya önceki seçim de
  /// GPS kaynaklıysa uygulanır.
  Future<void> setFromGps(String city) async {
    final current = state;
    if (current != null && current.source == RegionSource.manual) return;
    final selection = RegionSelection(
      city: city,
      district: current?.city == city ? current?.district : null,
      source: RegionSource.gps,
    );
    state = selection;
    await _persist(selection);
  }

  /// Elle seçimden GPS takibine geri dönüş.
  Future<void> followGps() async {
    final location = ref.read(locationControllerProvider).location;
    if (location == null) {
      state = null;
      await ref.read(sharedPreferencesProvider).remove(_regionKey);
      return;
    }
    final province = nearestProvince(location.latitude, location.longitude);
    final selection = RegionSelection(
      city: province.name,
      source: RegionSource.gps,
    );
    state = selection;
    await _persist(selection);
  }

  Future<void> _persist(RegionSelection selection) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_regionKey, jsonEncode(selection.toJson()));
  }
}

final regionControllerProvider =
    NotifierProvider<RegionController, RegionSelection?>(RegionController.new);

/// Son kullanılan bölge seçimleri (en yenisi başta).
class RecentRegionsController extends Notifier<List<RegionSelection>> {
  @override
  List<RegionSelection> build() {
    final raw = ref
        .read(sharedPreferencesProvider)
        .getString(_recentRegionsKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list)
          RegionSelection.fromJson(item as Map<String, dynamic>),
      ];
    } on Object {
      return const [];
    }
  }

  void add(RegionSelection selection) {
    final updated = [
      selection,
      ...state.where((item) => item != selection),
    ].take(AppConfig.maxRecentRegions).toList();
    state = updated;
    ref
        .read(sharedPreferencesProvider)
        .setString(
          _recentRegionsKey,
          jsonEncode([for (final item in updated) item.toJson()]),
        );
  }
}

final recentRegionsProvider =
    NotifierProvider<RecentRegionsController, List<RegionSelection>>(
      RecentRegionsController.new,
    );

/// Kullanıcı konumu ile elle seçilen bölge arasında olağan dışı mesafe.
class RegionMismatch {
  const RegionMismatch({required this.city, required this.distanceMeters});

  final String city;
  final double distanceMeters;
}

/// Elle seçilen bölge, kullanıcının gerçek konumundan çok uzaktaysa
/// (ör. konum Ankara'da, seçim Edirne) bilgi şeridi göstermek için sinyal
/// üretir. Elle seçim asla otomatik olarak ezilmez; kullanıcı isterse
/// "Konumuma dön" aksiyonuyla GPS bölgesine geçer.
final regionMismatchProvider = Provider<RegionMismatch?>((ref) {
  final region = ref.watch(regionControllerProvider);
  final location = ref.watch(
    locationControllerProvider.select((state) => state.location),
  );
  if (region == null || location == null) return null;
  if (region.source != RegionSource.manual) return null;
  final province = provinceByName(region.city);
  if (province == null) return null;
  final distance = haversineDistanceMeters(
    startLatitude: location.latitude,
    startLongitude: location.longitude,
    endLatitude: province.latitude,
    endLongitude: province.longitude,
  );
  if (distance <= AppConfig.regionMismatchThresholdKm * 1000) return null;
  return RegionMismatch(city: region.city, distanceMeters: distance);
});
