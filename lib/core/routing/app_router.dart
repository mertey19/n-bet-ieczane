import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/location/presentation/screens/region_picker_screen.dart';
import '../../features/onboarding/presentation/providers/onboarding_providers.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/pharmacies/presentation/screens/emergency_mode_screen.dart';
import '../../features/pharmacies/presentation/screens/map_screen.dart';
import '../../features/pharmacies/presentation/screens/nearby_screen.dart';
import '../../features/pharmacy_detail/presentation/screens/pharmacy_detail_screen.dart';
import '../../features/reports/presentation/screens/report_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import 'routes.dart';

/// Uygulama yönlendiricisi.
///
/// İlk açılışta onboarding'e, sonrasında ana sekmelere yönlendirir.
///
/// ÖNEMLİ: Router TEK örnektir. Onboarding durumu `watch` ile izlenip
/// router yeniden yaratılSAYDI, onboarding tamamlanır tamamlanmaz yapılan
/// `push` çağrıları eski örnekte kaybolurdu (ör. "şehir seçerek devam"
/// akışında bölge seçici hiç açılmazdı). Bunun yerine durum değişimi
/// [refreshListenable] ile redirect'in yeniden değerlendirilmesini sağlar.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.onDispose(refresh.dispose);
  ref.listen(onboardingCompletedProvider, (_, _) => refresh.value++);

  return GoRouter(
    initialLocation: AppRoutes.nearby,
    refreshListenable: refresh,
    redirect: (context, state) {
      final onboardingCompleted = ref.read(onboardingCompletedProvider);
      final goingToOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!onboardingCompleted && !goingToOnboarding) {
        return AppRoutes.onboarding;
      }
      if (onboardingCompleted && goingToOnboarding) {
        return AppRoutes.nearby;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.nearby,
                builder: (context, state) => const NearbyScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.map,
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.favorites,
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.pharmacyDetailPattern,
        builder: (context, state) =>
            PharmacyDetailScreen(pharmacyId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.emergency,
        builder: (context, state) => const EmergencyModeScreen(),
      ),
      GoRoute(
        path: AppRoutes.regionPicker,
        builder: (context, state) => const RegionPickerScreen(),
      ),
      GoRoute(
        path: AppRoutes.reportPattern,
        builder: (context, state) =>
            ReportScreen(pharmacyId: state.pathParameters['pharmacyId']!),
      ),
    ],
  );
});
