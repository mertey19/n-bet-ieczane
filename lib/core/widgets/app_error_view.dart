import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../errors/error_localizer.dart';

/// Hata durumlarında gösterilen ortak görünüm: ikon, mesaj ve tekrar dene.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.actionLabel,
    this.onAction,
  });

  final Object error;
  final VoidCallback? onRetry;

  /// "Ayarları aç" gibi hataya özel ek aksiyon.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              localizedErrorMessage(l10n, error),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (onRetry != null)
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.retry),
                  ),
                if (onAction != null && actionLabel != null)
                  OutlinedButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
