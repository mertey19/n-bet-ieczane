import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/entities/pharmacy_report.dart';
import '../domain/report_repository.dart';

/// Raporları Supabase'e iletir; backend yapılandırılmamışsa (demo mod)
/// cihazda saklar. Böylece akış her ortamda uçtan uca test edilebilir.
///
/// Sunucu tarafı rate limit (bkz. 20260730180000_report_rate_limit.sql)
/// kimliksiz gönderimleri ayırt edebilmek için kısa ömürlü bir client_key
/// bekler. Anahtar günlük döner; kalıcı cihaz parmak izi DEĞİLDİR ve başka
/// hiçbir amaçla kullanılmaz.
class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({
    required this._prefs,
    this._remote,
    String? storageScope,
  }) : _scope = storageScope ?? AppConfig.storageScope;

  final SharedPreferences _prefs;
  final SupabaseClient? _remote;
  final String _scope;

  String get _localKey => '${_scope}reports.local';
  String get _clientKeyKey => '${_scope}reports.clientKey';
  String get _clientKeyDayKey => '${_scope}reports.clientKeyDay';

  @override
  Future<void> submit(PharmacyReport report) async {
    final remote = _remote;
    if (remote == null) {
      await _storeLocally(report);
      return;
    }
    try {
      final row = report.toJson()..remove('created_at');
      row['user_id'] = remote.auth.currentSession?.user.id;
      row['client_key'] = await _ephemeralClientKey();
      await remote.from('pharmacy_reports').insert(row);
    } on PostgrestException catch (error) {
      if (error.code == 'P0429' || error.message.contains('rate_limited')) {
        throw const RateLimitedException();
      }
      throw ServerException(details: error.message);
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw NetworkException(error.toString());
    }
  }

  /// Günlük dönen rastgele anahtar; yalnızca rate limit gruplaması için.
  Future<String> _ephemeralClientKey() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final existing = _prefs.getString(_clientKeyKey);
    final existingDay = _prefs.getString(_clientKeyDayKey);
    if (existing != null && existingDay == today) return existing;

    final random = Random.secure();
    final key = List.generate(
      24,
      (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[random.nextInt(36)],
    ).join();
    await _prefs.setString(_clientKeyKey, key);
    await _prefs.setString(_clientKeyDayKey, today);
    return key;
  }

  Future<void> _storeLocally(PharmacyReport report) async {
    final raw = _prefs.getString(_localKey);
    List<dynamic> list;
    try {
      list = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
    } on Object {
      list = <dynamic>[];
    }
    list.add(report.toJson());
    await _prefs.setString(_localKey, jsonEncode(list));
    debugPrint(
      'Demo mod: rapor cihazda saklandı '
      '(${report.type.dbValue}, eczane ${report.pharmacyId}).',
    );
  }
}
