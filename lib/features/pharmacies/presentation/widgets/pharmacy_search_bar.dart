import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../providers/pharmacy_providers.dart';

/// Debounce'lu eczane arama çubuğu.
///
/// Sorgu global provider'da tutulduğu için sekme değişimlerinde kaybolmaz.
class PharmacySearchBar extends ConsumerStatefulWidget {
  const PharmacySearchBar({super.key});

  @override
  ConsumerState<PharmacySearchBar> createState() => _PharmacySearchBarState();
}

class _PharmacySearchBarState extends ConsumerState<PharmacySearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(pharmacySearchQueryProvider),
  );
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppConfig.searchDebounce, () {
      if (!mounted) return;
      ref.read(pharmacySearchQueryProvider.notifier).set(value);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    ref.read(pharmacySearchQueryProvider.notifier).clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
      child: TextField(
        controller: _controller,
        onChanged: (value) {
          _onChanged(value);
          // Temizle butonunun görünürlüğü için yerel rebuild.
          setState(() {});
        },
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.clearSearch,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _clear,
                ),
          isDense: false,
        ),
      ),
    );
  }
}
