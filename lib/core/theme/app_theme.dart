import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Durum rozetleri gibi bileşenlerde kullanılan semantik renkler.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.duty,
    required this.onDuty,
    required this.warning,
    required this.danger,
    required this.info,
  });

  /// Nöbetçi/açık durumunu vurgulayan renk.
  final Color duty;

  /// [duty] zemin olarak kullanıldığında üzerindeki içerik rengi.
  final Color onDuty;

  /// Eski veri, zayıf bağlantı gibi uyarılar.
  final Color warning;

  /// Yalnızca kritik uyarı ve acil aksiyonlar.
  final Color danger;

  /// Bilgilendirme vurgusu.
  final Color info;

  static const light = AppSemanticColors(
    duty: AppColors.dutyLight,
    onDuty: Colors.white,
    warning: AppColors.warningLight,
    danger: AppColors.dangerLight,
    info: AppColors.infoLight,
  );

  static const dark = AppSemanticColors(
    duty: AppColors.dutyDark,
    onDuty: Color(0xFF5B0810),
    warning: AppColors.warningDark,
    danger: AppColors.dangerDark,
    info: AppColors.infoDark,
  );

  @override
  AppSemanticColors copyWith({
    Color? duty,
    Color? onDuty,
    Color? warning,
    Color? danger,
    Color? info,
  }) {
    return AppSemanticColors(
      duty: duty ?? this.duty,
      onDuty: onDuty ?? this.onDuty,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      duty: Color.lerp(duty, other.duty, t)!,
      onDuty: Color.lerp(onDuty, other.onDuty, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

/// Tema verisinden semantik renklere kısa erişim.
extension AppSemanticColorsX on ThemeData {
  AppSemanticColors get semantic => extension<AppSemanticColors>()!;
}

/// Material 3 tabanlı açık ve koyu temalar.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final generatedScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    // "Clinical Precision": kırmızı yalnızca vurgu; yüzeyler soğuk ve temiz.
    final scheme = generatedScheme.copyWith(
      primary: isDark ? AppColors.dutyDark : AppColors.brand,
      onPrimary: isDark ? AppColors.brandDeep : Colors.white,
      primaryContainer: isDark
          ? const Color(0xFF7F111A)
          : const Color(0xFFFFDAD6),
      onPrimaryContainer: isDark
          ? const Color(0xFFFFDAD6)
          : AppColors.brandDeep,
      secondary: isDark ? const Color(0xFFC6C6C9) : const Color(0xFF5D5E61),
      onSecondary: isDark ? const Color(0xFF2F3033) : Colors.white,
      secondaryContainer: isDark
          ? const Color(0xFF2A3138)
          : const Color(0xFFE2E7EC),
      onSecondaryContainer: isDark
          ? const Color(0xFFC9D2DB)
          : const Color(0xFF45474A),
      tertiary: isDark ? const Color(0xFFC5C7C8) : const Color(0xFF595B5C),
      surface: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      onSurface: isDark ? const Color(0xFFE9F2FB) : const Color(0xFF141D23),
      onSurfaceVariant: isDark
          ? const Color(0xFFAAB4BE)
          : const Color(0xFF454C52),
      surfaceContainerLowest: isDark ? const Color(0xFF161C22) : Colors.white,
      surfaceContainerLow: isDark
          ? const Color(0xFF1A2127)
          : const Color(0xFFECF5FE),
      surfaceContainer: isDark
          ? const Color(0xFF1F262D)
          : const Color(0xFFE6EFF8),
      surfaceContainerHigh: isDark
          ? const Color(0xFF242C34)
          : const Color(0xFFE0E9F2),
      surfaceContainerHighest: isDark
          ? const Color(0xFF2A323A)
          : const Color(0xFFDBE4ED),
      outline: isDark ? const Color(0xFF77828C) : const Color(0xFF6E7A85),
      outlineVariant: isDark
          ? const Color(0xFF323B44)
          : const Color(0xFFD5E0EA),
    );
    final semantic = brightness == Brightness.light
        ? AppSemanticColors.light
        : AppSemanticColors.dark;
    // Inter, assets/fonts altında paketlidir (bkz. pubspec.yaml); tipografi
    // Clinical Precision tasarım sistemini izler.
    final baseTextTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
    ).textTheme;
    final textTheme = baseTextTheme.copyWith(
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Inter',
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        titleSpacing: 20,
        iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        // Marka başlığı tasarım gereği medikal kırmızı (Clinical Precision).
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primary.withValues(alpha: 0.1),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: Colors.transparent,
        // Aktif sekme: dolgulu kırmızı hap (stitch ana ekran referansı).
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            size: selected ? 26 : 24,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.labelLarge,
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Arama/giriş alanları açık mavi-gri dolgulu (stitch favoriler ekranı).
        fillColor: isDark
            ? scheme.surfaceContainerLow
            : const Color(0xFFECF5FE),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 3,
        highlightElevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.75),
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? scheme.surfaceContainerHighest
            : AppColors.brandDeep,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: const ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    );
  }
}
