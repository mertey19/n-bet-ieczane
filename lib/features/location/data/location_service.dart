import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart'
    hide LocationServiceDisabledException;
import 'package:permission_handler/permission_handler.dart' as permission;

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/entities/user_location.dart';

/// Konum izni akışındaki olası durumlar.
enum LocationPermissionStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

/// Geolocator'ı saran, hataları [AppException] türlerine çeviren servis.
class LocationService {
  const LocationService();

  Future<LocationPermissionStatus> checkStatus() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationPermissionStatus.serviceDisabled;
      }
      return _map(await Geolocator.checkPermission());
    } on Object {
      // Konum desteği olmayan platformlarda (ör. bazı masaüstü kurulumları)
      // uygulama kilitlenmez; manuel şehir seçimine düşülür.
      return LocationPermissionStatus.denied;
    }
  }

  Future<LocationPermissionStatus> requestPermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationPermissionStatus.serviceDisabled;
      }
      final current = await Geolocator.checkPermission();
      if (current == LocationPermission.deniedForever) {
        return LocationPermissionStatus.deniedForever;
      }
      if (current == LocationPermission.denied) {
        return _map(await Geolocator.requestPermission());
      }
      return _map(current);
    } on Object {
      return LocationPermissionStatus.denied;
    }
  }

  /// Konumu alır; başarısızlıkta ilgili [AppException] fırlatır.
  Future<UserLocation> getCurrentPosition() async {
    final status = await requestPermission();
    switch (status) {
      case LocationPermissionStatus.serviceDisabled:
        throw const LocationServiceDisabledException();
      case LocationPermissionStatus.denied:
        throw const LocationPermissionDeniedException();
      case LocationPermissionStatus.deniedForever:
        throw const LocationPermissionDeniedException(permanent: true);
      case LocationPermissionStatus.granted:
        break;
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: AppConfig.locationTimeout,
        ),
      );
      return UserLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        timestamp: position.timestamp,
      );
    } on TimeoutException {
      throw const LocationUnavailableException('Konum zaman aşımı');
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw LocationUnavailableException(error.toString());
    }
  }

  /// Kalıcı ret durumunda kullanıcıyı uygulama izin ayarlarına yönlendirir.
  Future<void> openAppSettings() async {
    await permission.openAppSettings();
  }

  /// Konum servisleri kapalıysa sistem konum ayarlarını açar.
  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } on Object {
      await permission.openAppSettings();
    }
  }

  LocationPermissionStatus _map(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationPermissionStatus.granted;
      case LocationPermission.deniedForever:
        return LocationPermissionStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationPermissionStatus.denied;
    }
  }
}

final locationServiceProvider = Provider<LocationService>((ref) {
  return const LocationService();
});
