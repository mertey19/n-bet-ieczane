import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/preferences.dart';
import '../../data/report_repository_impl.dart';
import '../../domain/entities/pharmacy_report.dart';
import '../../domain/report_repository.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepositoryImpl(
    prefs: ref.watch(sharedPreferencesProvider),
    remote: AppConfig.supabaseConfigured ? Supabase.instance.client : null,
  );
});

/// Rapor gönderim durumu; ekran kapatıldığında sıfırlanır.
class ReportSubmitController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Başarılıysa `true` döner; hata durumunda state üzerinden okunur.
  Future<bool> submit(PharmacyReport report) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(reportRepositoryProvider).submit(report),
    );
    return !state.hasError;
  }
}

final reportSubmitProvider =
    AutoDisposeAsyncNotifierProvider<ReportSubmitController, void>(
      ReportSubmitController.new,
    );
