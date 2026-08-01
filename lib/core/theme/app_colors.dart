import 'package:flutter/material.dart';

/// Marka ve semantik renklerin tek kaynağı.
///
/// "Clinical Precision" tasarım sistemi: yüksek görünürlüklü medikal kırmızı
/// yalnızca marka, kritik CTA ve acil durum vurgularında; yüzeyler soğuk,
/// klinik beyaz-mavi tonlarda. Widget'lar renkleri doğrudan değil,
/// [ColorScheme] veya `AppSemanticColors` theme extension'ı üzerinden kullanır.
abstract final class AppColors {
  /// Medikal kırmızı: güven ve aciliyet; yalnızca kritik vurgular için.
  static const Color seed = Color(0xFFB90014);
  static const Color brand = Color(0xFFB90014);
  static const Color brandDeep = Color(0xFF93000D);
  static const Color accent = Color(0xFFE31B23);

  /// Yüzeyler saf beyaza yakın, soğuk (mavi altı tonlu) klinik his verir.
  static const Color surfaceLight = Color(0xFFF6FAFF);
  static const Color surfaceDark = Color(0xFF11161B);

  // Açık tema semantik renkleri.
  static const Color dutyLight = Color(0xFFB90014);
  static const Color warningLight = Color(0xFF8A4A00);
  static const Color dangerLight = Color(0xFF93000A);
  static const Color infoLight = Color(0xFF3A5A78);

  // Koyu tema semantik renkleri (yüksek kontrast için açıltılmış tonlar).
  static const Color dutyDark = Color(0xFFFFB4AC);
  static const Color warningDark = Color(0xFFFFB877);
  static const Color dangerDark = Color(0xFFFF8B94);
  static const Color infoDark = Color(0xFFA9C7E2);

  /// Splash ve marka arka planları.
  static const Color splashLight = Color(0xFFF6FAFF);
  static const Color splashDark = Color(0xFF11161B);
}
