import 'entities/pharmacy_report.dart';

/// Bilgi hatası bildirimlerini ileten sözleşme.
abstract class ReportRepository {
  Future<void> submit(PharmacyReport report);
}
