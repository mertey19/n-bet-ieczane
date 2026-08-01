import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../providers/onboarding_providers.dart';

/// İlk açılışta konum izninin neden istendiğini açıklayan ekran.
///
/// Kullanıcı izin vermek istemezse şehir seçerek devam edebilir; uygulama
/// konum izni olmadan da tamamen kullanılabilir.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _continueWithLocation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final router = GoRouter.of(context);
    // İzin akışı ve konum alma; reddedilse bile uygulamaya devam edilir,
    // ana ekran ilgili yönlendirmeyi gösterir.
    await ref.read(locationControllerProvider.notifier).refresh();
    await ref.read(onboardingCompletedProvider.notifier).complete();
    router.go(AppRoutes.nearby);
  }

  Future<void> _continueWithCity(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    await ref.read(onboardingCompletedProvider.notifier).complete();
    router.go(AppRoutes.nearby);
    router.push(AppRoutes.regionPicker);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isLocating = ref.watch(
      locationControllerProvider.select((state) => state.isLocating),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 24),
                      Container(
                        width: 112,
                        height: 112,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.colorScheme.primary,
                              Color.lerp(
                                theme.colorScheme.primary,
                                theme.colorScheme.secondary,
                                0.46,
                              )!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(34),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.24,
                              ),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        l10n.appTitle,
                        style: theme.textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.onboardingTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.onboardingBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  Icons.shield_outlined,
                                  size: 21,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l10n.onboardingPrivacyNote,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: isLocating
                      ? null
                      : () => _continueWithLocation(context, ref),
                  icon: isLocating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(l10n.onboardingUseLocation),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: isLocating
                      ? null
                      : () => _continueWithCity(context, ref),
                  icon: const Icon(Icons.location_city_rounded),
                  label: Text(l10n.onboardingPickCity),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
