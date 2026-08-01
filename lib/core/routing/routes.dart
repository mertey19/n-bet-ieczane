/// Uygulamadaki tüm rota adları ve yolları.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String nearby = '/nearby';
  static const String map = '/map';
  static const String favorites = '/favorites';
  static const String settings = '/settings';
  static const String emergency = '/emergency';
  static const String regionPicker = '/region-picker';

  static const String pharmacyDetailPattern = '/pharmacy/:id';
  static String pharmacyDetail(String id) => '/pharmacy/$id';

  static const String reportPattern = '/report/:pharmacyId';
  static String report(String pharmacyId) => '/report/$pharmacyId';
}
