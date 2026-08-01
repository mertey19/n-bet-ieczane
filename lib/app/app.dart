import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/presentation/providers/theme_providers.dart';
import '../l10n/generated/app_localizations.dart';

/// Uygulama kökü: tema, yerelleştirme ve yönlendirme burada bağlanır.
class NobetciEczanemApp extends ConsumerWidget {
  const NobetciEczanemApp({super.key, this.locale});

  /// Verilirse sistem dili yerine bu dil kullanılır (testlerde sabitlenir).
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
