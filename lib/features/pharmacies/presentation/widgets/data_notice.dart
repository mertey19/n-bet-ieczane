import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/data_freshness.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../providers/pharmacy_providers.dart';

/// Kullanıcı arama/yol tarifi gibi bir aksiyon başlatırken veri demo ya da
/// eskiyse görünür bir uyarı gösterir. Aksiyon engellenmez; kullanıcı
/// uyarıyı görerek devam eder.
void showDataNoticeIfNeeded(BuildContext context, WidgetRef ref) {
  final result = ref.read(dutyPharmaciesProvider).valueOrNull;
  if (result == null) return;
  final l10n = AppLocalizations.of(context);

  String? notice;
  if (result.isDemo) {
    notice = l10n.actionDemoNotice;
  } else {
    final freshness = freshnessForAge(
      DateTime.now().difference(result.fetchedAt),
      thresholds: AppConfig.freshnessThresholds,
    );
    if (result.isStale || freshness == DataFreshness.stale) {
      notice = l10n.actionStaleNotice;
    }
  }
  if (notice == null) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(notice)),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
}

/// Kaynak kodunu kullanıcı diline çevirir.
String sourceDisplayName(AppLocalizations l10n, String source) {
  return switch (source) {
    'mock' => l10n.dataSourceMock,
    'seed' => l10n.sourceSeed,
    'import' ||
    'sync' ||
    'rest' ||
    'json_file' ||
    'csv_file' => l10n.sourceImport,
    'manual' => l10n.sourceManual,
    'izmir_open_api' => l10n.dataSourceIzmirOpenApi,
    _ => l10n.sourceUnknown,
  };
}
