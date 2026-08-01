import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/services/preferences.dart';
import 'package:nobetci_eczanem/core/theme/app_theme.dart';
import 'package:nobetci_eczanem/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget testleri için tema + Türkçe yerelleştirme + Riverpod sarmalayıcısı.
///
/// [prefsValues] ile SharedPreferences başlangıç değerleri verilebilir.
Future<void> pumpLocalized(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Map<String, Object> prefsValues = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('tr'),
        home: child,
      ),
    ),
  );
}
