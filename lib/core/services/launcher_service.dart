import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../errors/app_exception.dart';
import '../utils/geo_utils.dart';
import '../utils/phone_utils.dart';

final launcherServiceProvider = Provider<LauncherService>((ref) {
  return const LauncherService();
});

/// Yol tarifi için platforma uygun URI adaylarını üretir (sırayla denenir).
///
/// Öncelik koordinattır; koordinat geçersizse encode edilmiş adresle arama
/// yapılır. Saf fonksiyondur ve birim testiyle doğrulanır.
List<Uri> buildDirectionUris({
  required double latitude,
  required double longitude,
  String? label,
  String? address,
  required TargetPlatform platform,
}) {
  if (isValidCoordinate(latitude, longitude)) {
    return [
      if (platform == TargetPlatform.android)
        Uri.parse(
          'geo:$latitude,$longitude?q=$latitude,$longitude'
          '${label == null ? '' : '(${Uri.encodeComponent(label)})'}',
        ),
      if (platform == TargetPlatform.iOS)
        Uri.parse('https://maps.apple.com/?daddr=$latitude,$longitude'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1'
        '&destination=$latitude,$longitude',
      ),
    ];
  }
  final trimmedAddress = address?.trim() ?? '';
  if (trimmedAddress.isEmpty) return const [];
  final query = Uri.encodeComponent(trimmedAddress);
  return [
    if (platform == TargetPlatform.android) Uri.parse('geo:0,0?q=$query'),
    if (platform == TargetPlatform.iOS)
      Uri.parse('https://maps.apple.com/?q=$query'),
    Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
  ];
}

/// Harici uygulamaları (telefon, harita, paylaşım) açan servis.
///
/// Tüm başarısızlıklar [LaunchFailedException] olarak fırlatılır; sunum
/// katmanı bunu kullanıcı dostu bir mesaja çevirir.
class LauncherService {
  const LauncherService();

  /// Telefon uygulamasını numara çevrili olarak açar.
  ///
  /// Dahili/ek içeren girdilerde yalnızca ana numara aranır; geçersiz
  /// numarada uygulama çökmez, kullanıcı dostu hata üretilir.
  Future<void> callPhone(String phoneNumber) async {
    final normalized = normalizePhoneNumber(primaryPhoneSegment(phoneNumber));
    if (normalized.replaceAll('+', '').length < 3) {
      throw const LaunchFailedException('Telefon numarası geçersiz');
    }
    await _launch(Uri(scheme: 'tel', path: normalized));
  }

  /// Varsayılan harita uygulamasında hedefe yol tarifi başlatır.
  ///
  /// Önce koordinat kullanılır; koordinat geçersizse adresle arama yapılır.
  /// Android'de `geo:` şeması, iOS'ta Apple Haritalar denenir; hiçbiri
  /// açılamazsa her platformda çalışan Google Maps web bağlantısına düşülür.
  Future<void> openDirections({
    required double latitude,
    required double longitude,
    String? label,
    String? address,
  }) async {
    final candidates = buildDirectionUris(
      latitude: latitude,
      longitude: longitude,
      label: label,
      address: address,
      platform: defaultTargetPlatform,
    );
    if (candidates.isEmpty) {
      throw const LaunchFailedException('Koordinat ve adres bilgisi yok');
    }
    for (final uri in candidates) {
      if (await _tryLaunch(uri)) return;
    }
    throw const LaunchFailedException('Harita uygulaması açılamadı');
  }

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }

  Future<void> _launch(Uri uri) async {
    if (!await _tryLaunch(uri)) {
      throw LaunchFailedException('Açılamadı: ${uri.scheme}');
    }
  }
}
