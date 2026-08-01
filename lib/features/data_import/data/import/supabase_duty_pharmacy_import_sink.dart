import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/duty_pharmacy_import_result.dart';
import '../../domain/duty_pharmacy_import_sink.dart';
import '../../domain/normalized_duty_pharmacy_record.dart';

/// Kayıtları Supabase'e uygulayan sink.
///
/// Yazma yetkisi RLS ile `admin` rolüne sınırlıdır; bu sınıf yalnızca admin
/// oturumu açmış bir istemciden veya sunucu tarafından (Edge Function,
/// service role) çalışır. Mobil uygulamadaki normal kullanıcı akışları bu
/// sınıfı KULLANMAZ ve service role anahtarı mobil pakete konmaz.
///
/// Eşleştirme stratejisi:
/// * `external_id` varsa `(source, external_id)`
/// * yoksa `(name, city, district)` doğal anahtarı
/// Nöbet kaydı `(pharmacy_id, duty_start)` ile eşleştirilir; böylece aynı
/// kayıt tekrar geldiğinde çoğaltılmaz, güncellenir.
class SupabaseDutyPharmacyImportSink implements DutyPharmacyImportSink {
  SupabaseDutyPharmacyImportSink(this._client);

  final SupabaseClient _client;

  @override
  Future<ImportApplyResult> apply(
    List<NormalizedDutyPharmacyRecord> records,
  ) async {
    var inserted = 0;
    var updated = 0;
    var failed = 0;
    final issues = <ImportRowIssue>[];

    for (var index = 0; index < records.length; index++) {
      final record = records[index];
      try {
        final pharmacyId = await _upsertPharmacy(record);
        final dutyInserted = await _upsertDutySchedule(pharmacyId, record);
        if (dutyInserted) {
          inserted++;
        } else {
          updated++;
        }
      } on Object catch (error) {
        failed++;
        issues.add(
          ImportRowIssue(
            rowNumber: index + 1,
            message: 'Kayıt uygulanamadı: $error',
            externalId: record.externalId.isEmpty ? null : record.externalId,
          ),
        );
      }
    }
    return ImportApplyResult(
      insertedCount: inserted,
      updatedCount: updated,
      failedCount: failed,
      issues: issues,
    );
  }

  Future<String> _upsertPharmacy(NormalizedDutyPharmacyRecord record) async {
    final values = <String, Object?>{
      'name': record.pharmacyName,
      'phone': record.phone ?? '',
      'address': record.address,
      'city': record.city,
      'district': record.district,
      if (record.latitude != null) 'latitude': record.latitude,
      if (record.longitude != null) 'longitude': record.longitude,
      'source': record.source,
      'is_verified': true,
      if (record.externalId.isNotEmpty) 'external_id': record.externalId,
    };

    final existingQuery = _client.from('pharmacies').select('id');
    final Map<String, dynamic>? existing;
    if (record.externalId.isNotEmpty) {
      existing = await existingQuery
          .eq('source', record.source)
          .eq('external_id', record.externalId)
          .maybeSingle();
    } else {
      existing = await existingQuery
          .eq('name', record.pharmacyName)
          .eq('city', record.city)
          .eq('district', record.district)
          .maybeSingle();
    }

    if (existing != null) {
      final id = existing['id'] as String;
      // Koordinatı olmayan güncelleme mevcut koordinatı silmesin.
      await _client.from('pharmacies').update(values).eq('id', id);
      return id;
    }
    final row = await _client
        .from('pharmacies')
        .insert({
          ...values,
          'latitude': record.latitude ?? 0,
          'longitude': record.longitude ?? 0,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// `true` dönerse yeni nöbet kaydı eklendi, `false` ise mevcut güncellendi.
  Future<bool> _upsertDutySchedule(
    String pharmacyId,
    NormalizedDutyPharmacyRecord record,
  ) async {
    final existing = await _client
        .from('duty_schedules')
        .select('id')
        .eq('pharmacy_id', pharmacyId)
        .eq('duty_start', record.dutyStart.toUtc().toIso8601String())
        .maybeSingle();

    final values = {
      'pharmacy_id': pharmacyId,
      'duty_start': record.dutyStart.toUtc().toIso8601String(),
      'duty_end': record.dutyEnd.toUtc().toIso8601String(),
      'source': record.source,
      'source_reference': record.sourceReference,
      'last_verified_at': record.fetchedAt.toUtc().toIso8601String(),
    };
    if (existing != null) {
      await _client
          .from('duty_schedules')
          .update(values)
          .eq('id', existing['id'] as String);
      return false;
    }
    await _client.from('duty_schedules').insert(values);
    return true;
  }
}
