import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/error_localizer.dart';
import '../../../../core/services/preferences.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../../pharmacies/presentation/providers/pharmacy_providers.dart';
import '../../domain/entities/pharmacy_report.dart';
import '../providers/report_providers.dart';

/// Bilgi hatası bildirim ekranı.
///
/// Gereksiz kişisel veri toplanmaz; cihaz konumu yalnızca kullanıcı
/// açıkça işaretlerse rapora eklenir.
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.pharmacyId});

  final String pharmacyId;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  ReportType _type = ReportType.wrongDutyInfo;
  bool _includeLocation = false;
  String? _descriptionError;
  final TextEditingController _descriptionController = TextEditingController();

  static const int _maxDescriptionLength = 500;

  String get _cooldownKey => 'reports.lastSubmit.${widget.pharmacyId}';

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  /// Aynı eczaneye kısa aralıkla tekrar rapor gönderimini engeller
  /// (istemci tarafı; sunucu tarafı rate limit Edge Function notlarında).
  bool _isInCooldown() {
    final raw = ref.read(sharedPreferencesProvider).getString(_cooldownKey);
    final last = raw == null ? null : DateTime.tryParse(raw);
    if (last == null) return false;
    return DateTime.now().difference(last) < AppConfig.reportCooldown;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final description = _descriptionController.text.trim();

    // Açıklama gerektiren türlerde boş gönderime izin verilmez; taslak
    // metin korunur, yalnızca hata gösterilir.
    if (_type.requiresDescription && description.isEmpty) {
      setState(() => _descriptionError = l10n.reportDescriptionRequired);
      return;
    }
    setState(() => _descriptionError = null);

    if (_isInCooldown()) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportCooldown)));
      return;
    }

    final location = _includeLocation
        ? ref.read(locationControllerProvider).location
        : null;
    final success = await ref
        .read(reportSubmitProvider.notifier)
        .submit(
          PharmacyReport(
            pharmacyId: widget.pharmacyId,
            type: _type,
            description: description.isEmpty ? null : description,
            latitude: location?.latitude,
            longitude: location?.longitude,
            createdAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    if (success) {
      await ref
          .read(sharedPreferencesProvider)
          .setString(_cooldownKey, DateTime.now().toIso8601String());
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportSuccess)));
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    }
    // Başarısızlıkta ekran kapatılmaz; açıklama taslağı korunur ve hata
    // build içinde gösterilir.
  }

  String _typeLabel(AppLocalizations l10n, ReportType type) => switch (type) {
    ReportType.pharmacyClosed => l10n.reportTypeClosed,
    ReportType.wrongPhone => l10n.reportTypeWrongPhone,
    ReportType.wrongAddress => l10n.reportTypeWrongAddress,
    ReportType.wrongLocation => l10n.reportTypeWrongLocation,
    ReportType.wrongDutyInfo => l10n.reportTypeWrongDuty,
    ReportType.notInRegion => l10n.reportTypeNotInRegion,
    ReportType.duplicateEntry => l10n.reportTypeDuplicate,
    ReportType.other => l10n.reportTypeOther,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final submitState = ref.watch(reportSubmitProvider);
    final pharmacy = ref.watch(pharmacyByIdProvider(widget.pharmacyId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (pharmacy != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                pharmacy.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Card(
            child: RadioGroup<ReportType>(
              groupValue: _type,
              onChanged: (value) => setState(() => _type = value ?? _type),
              child: Column(
                children: [
                  for (final type in ReportType.values)
                    RadioListTile<ReportType>(
                      value: type,
                      title: Text(_typeLabel(l10n, type)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            maxLength: _maxDescriptionLength,
            decoration: InputDecoration(
              hintText: l10n.reportDescriptionHint,
              alignLabelWithHint: true,
              errorText: _descriptionError,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              value: _includeLocation,
              onChanged: (value) => setState(() => _includeLocation = value),
              title: Text(l10n.reportIncludeLocation),
              subtitle: Text(l10n.reportIncludeLocationNote),
            ),
          ),
          const SizedBox(height: 16),
          if (submitState.hasError)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                localizedErrorMessage(l10n, submitState.error!),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          FilledButton.icon(
            onPressed: submitState.isLoading ? null : _submit,
            icon: submitState.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(l10n.reportSubmit),
          ),
        ],
      ),
    );
  }
}
