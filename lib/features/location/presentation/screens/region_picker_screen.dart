import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/turkey_provinces.dart';
import '../../domain/entities/region.dart';
import '../providers/location_providers.dart';

/// Aranabilir şehir ve ilçe seçim ekranı.
///
/// İki adımlıdır: önce il, ardından (birden fazla ilçe varsa) ilçe seçilir.
/// Son kullanılan bölgeler hızlı erişim için üstte listelenir.
class RegionPickerScreen extends ConsumerStatefulWidget {
  const RegionPickerScreen({super.key});

  @override
  ConsumerState<RegionPickerScreen> createState() => _RegionPickerScreenState();
}

class _RegionPickerScreenState extends ConsumerState<RegionPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  Province? _selectedProvince;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _select(String city, String? district) async {
    await ref
        .read(regionControllerProvider.notifier)
        .selectManual(city, district);
    if (mounted) context.pop();
  }

  void _openProvince(Province province) {
    if (province.districts.length <= 1) {
      _select(province.name, null);
      return;
    }
    setState(() {
      _selectedProvince = province;
      _query = '';
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final province = _selectedProvince;
    return PopScope(
      canPop: province == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _selectedProvince = null;
            _query = '';
            _searchController.clear();
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            province == null
                ? l10n.regionPickerTitle
                : l10n.districtPickerTitle(province.name),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: l10n.regionSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                textInputAction: TextInputAction.search,
              ),
            ),
            Expanded(
              child: province == null
                  ? _ProvinceList(
                      query: _query,
                      onSelected: _openProvince,
                      onManualSelect: _select,
                    )
                  : _DistrictList(
                      province: province,
                      query: _query,
                      onSelected: (district) =>
                          _select(province.name, district),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProvinceList extends ConsumerWidget {
  const _ProvinceList({
    required this.query,
    required this.onSelected,
    required this.onManualSelect,
  });

  final String query;
  final ValueChanged<Province> onSelected;
  final Future<void> Function(String city, String? district) onManualSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final coverageCity = AppConfig.dataCoverageCity;
    final availableProvinces = coverageCity == null
        ? turkeyProvinces
        : [
            for (final province in turkeyProvinces)
              if (province.name == coverageCity) province,
          ];
    final recents = [
      for (final recent in ref.watch(recentRegionsProvider))
        if (coverageCity == null || recent.city == coverageCity) recent,
    ];
    final filtered = query.isEmpty
        ? availableProvinces
        : [
            for (final province in availableProvinces)
              if (containsTr(province.name, query)) province,
          ];

    return ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.my_location_rounded),
          title: Text(l10n.regionUseMyLocation),
          onTap: () async {
            final navigator = GoRouter.of(context);
            await ref.read(regionControllerProvider.notifier).followGps();
            await ref.read(locationControllerProvider.notifier).refresh();
            navigator.pop();
          },
        ),
        if (recents.isNotEmpty && query.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              l10n.regionRecent,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          for (final recent in recents)
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(
                recent.district == null
                    ? recent.city
                    : '${recent.city} / ${recent.district}',
              ),
              onTap: () => onManualSelect(recent.city, recent.district),
            ),
          const Divider(),
        ],
        for (final province in filtered)
          ListTile(
            leading: SizedBox(
              width: 32,
              child: Text(
                '${province.plateCode}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            title: Text(province.name),
            trailing: province.districts.length > 1
                ? const Icon(Icons.chevron_right_rounded)
                : null,
            onTap: () => onSelected(province),
          ),
      ],
    );
  }
}

class _DistrictList extends StatelessWidget {
  const _DistrictList({
    required this.province,
    required this.query,
    required this.onSelected,
  });

  final Province province;
  final String query;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filtered = query.isEmpty
        ? province.districts
        : [
            for (final district in province.districts)
              if (containsTr(district, query)) district,
          ];
    return ListView(
      children: [
        if (query.isEmpty)
          ListTile(
            leading: const Icon(Icons.apps_rounded),
            title: Text(l10n.regionAllDistricts),
            onTap: () => onSelected(null),
          ),
        for (final district in filtered)
          ListTile(
            leading: const Icon(Icons.location_city_rounded),
            title: Text(district),
            onTap: () => onSelected(district),
          ),
      ],
    );
  }
}
