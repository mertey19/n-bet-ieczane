import 'package:yaml/yaml.dart';

import 'duty_pharmacy_record_parser.dart';

/// Sayfalama yapılandırması (yapı hazırdır; REST adaptörü `page` türünü
/// destekler, `cursor` ileride eklenecektir).
class ProfilePagination {
  const ProfilePagination({
    this.type = 'none',
    this.pageParam = 'page',
    this.sizeParam = 'per_page',
    this.pageSize = 500,
    this.cursorPath,
  });

  final String type; // none | page | cursor
  final String pageParam;
  final String sizeParam;
  final int pageSize;
  final String? cursorPath;
}

/// HTTP davranışı; merkezi olarak profil üzerinden yönetilir.
class ProfileHttp {
  const ProfileHttp({this.timeoutSeconds = 20, this.retries = 2});

  final int timeoutSeconds;
  final int retries;
}

/// Konfigürasyon tabanlı veri kaynağı profili.
///
/// Her resmî/izinli kaynak için kod yazmak yerine `config/data_sources/`
/// altına bir YAML profili eklenir. Credential profile İÇİNDE TUTULMAZ;
/// URL ve token yalnızca environment variable üzerinden gelir.
class DataSourceProfile {
  const DataSourceProfile({
    required this.id,
    required this.name,
    required this.enabled,
    required this.format,
    required this.timezone,
    this.priority = 100,
    this.urlEnv,
    this.tokenEnv,
    this.rootPath,
    this.fieldMapping = const {},
    this.pagination = const ProfilePagination(),
    this.http = const ProfileHttp(),
  });

  final String id;
  final String name;

  /// Devre dışı kaynak asla çalıştırılmaz.
  final bool enabled;

  /// `json` | `csv` (dosya) | `rest` (uzak JSON dizisi).
  final String format;

  /// Kaynağın saat dilimi (IANA adı). Kayıtlarda offset yoksa bu dilimin
  /// sabit UTC farkı uygulanır (bkz. [applyTimezoneIfNaive]).
  final String timezone;

  /// Birden fazla kaynak çakıştığında küçük değer öncelikli kabul edilir.
  final int priority;

  /// Kaynak URL'sinin okunacağı environment variable adı (credential değil,
  /// adres bile profile yazılmaz; ortamdan gelir).
  final String? urlEnv;

  /// Bearer token'ın okunacağı environment variable adı.
  final String? tokenEnv;

  /// JSON kökünden kayıt listesine nokta ayrılmış yol (ör. `data.items`).
  final String? rootPath;

  /// Hedef alan -> kaynak alan eşlemesi. Hedef alanlar [ImportFields] ile
  /// sınırlıdır; bilinmeyen hedef alan hata olarak raporlanır.
  final Map<String, String> fieldMapping;

  final ProfilePagination pagination;
  final ProfileHttp http;

  /// Bilinen saat dilimlerinin sabit UTC farkları. Türkiye 2016'dan beri
  /// kalıcı UTC+3 kullanır (DST yok); bu nedenle sabit fark güvenlidir.
  static const Map<String, String> _fixedUtcOffsets = {
    'Europe/Istanbul': '+03:00',
    'UTC': 'Z',
  };

  /// Offset içermeyen ("naive") ISO zaman metnine profil saat diliminin
  /// sabit farkını ekler; offset'liyse dokunmaz. Bilinmeyen dilimde metin
  /// aynen döner ve çağıran taraf uyarı üretir.
  String applyTimezoneIfNaive(String isoText) {
    final trimmed = isoText.trim();
    final hasOffset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(trimmed);
    if (hasOffset) return trimmed;
    final offset = _fixedUtcOffsets[timezone];
    if (offset == null) return trimmed;
    return '$trimmed$offset';
  }

  bool get timezoneKnown => _fixedUtcOffsets.containsKey(timezone);

  /// Ham kaynak satırını, alan eşlemesini ve saat dilimini uygulayarak
  /// import hattının beklediği standart alan adlarına çevirir.
  Map<String, Object?> mapRow(Map<String, Object?> raw) {
    final mapped = <String, Object?>{};
    for (final entry in fieldMapping.entries) {
      mapped[entry.key] = raw[entry.value];
    }
    for (final field in [ImportFields.dutyStart, ImportFields.dutyEnd]) {
      final value = mapped[field];
      if (value is String) mapped[field] = applyTimezoneIfNaive(value);
    }
    return mapped;
  }
}

class ProfileParseResult {
  const ProfileParseResult({this.profile, this.issues = const []});

  final DataSourceProfile? profile;
  final List<String> issues;

  bool get isValid => profile != null;
}

const Set<String> _knownRootKeys = {
  'id',
  'name',
  'enabled',
  'format',
  'timezone',
  'priority',
  'url_env',
  'token_env',
  'root_path',
  'field_mapping',
  'pagination',
  'http',
};

const Set<String> _allowedFormats = {'json', 'csv', 'rest'};

/// YAML profil metnini ayrıştırır ve doğrular.
///
/// * Zorunlu alanlar: `id`, `format`, `field_mapping`.
/// * Bilinmeyen kök alanlar uygulamayı ÇÖKERTMEZ; uyarı olarak raporlanır.
/// * Bilinmeyen hedef alan (field_mapping anahtarı) hata sayılır; sessiz
///   veri kaybı yerine açık rapor tercih edilir.
ProfileParseResult parseDataSourceProfile(String yamlText) {
  final issues = <String>[];
  Object? decoded;
  try {
    decoded = loadYaml(yamlText);
  } on Object catch (error) {
    return ProfileParseResult(issues: ['Geçersiz YAML: $error']);
  }
  if (decoded is! Map) {
    return ProfileParseResult(issues: ['Profil kökü bir nesne olmalı']);
  }
  final map = Map<String, Object?>.from(decoded);

  for (final key in map.keys) {
    if (!_knownRootKeys.contains(key)) {
      issues.add("Bilinmeyen alan yok sayıldı: '$key'");
    }
  }

  final id = map['id']?.toString().trim() ?? '';
  if (id.isEmpty) issues.add('Zorunlu alan eksik: id');
  final format = map['format']?.toString().trim() ?? '';
  if (!_allowedFormats.contains(format)) {
    issues.add("format 'json' | 'csv' | 'rest' olmalı (gelen: '$format')");
  }

  final mappingRaw = map['field_mapping'];
  final fieldMapping = <String, String>{};
  if (mappingRaw is! Map || mappingRaw.isEmpty) {
    issues.add('Zorunlu alan eksik: field_mapping');
  } else {
    const allowedTargets = {
      ImportFields.externalId,
      ImportFields.name,
      ImportFields.city,
      ImportFields.district,
      ImportFields.address,
      ImportFields.phone,
      ImportFields.latitude,
      ImportFields.longitude,
      ImportFields.dutyStart,
      ImportFields.dutyEnd,
    };
    for (final entry in mappingRaw.entries) {
      final target = entry.key.toString();
      if (!allowedTargets.contains(target)) {
        issues.add("field_mapping bilinmeyen hedef alan: '$target'");
        continue;
      }
      fieldMapping[target] = entry.value.toString();
    }
    for (final required in ImportFields.required) {
      if (!fieldMapping.containsKey(required)) {
        issues.add("field_mapping zorunlu hedefi eksik: '$required'");
      }
    }
  }

  final hasErrors = issues.any((issue) => !issue.startsWith('Bilinmeyen alan'));
  if (hasErrors) return ProfileParseResult(issues: issues);

  ProfilePagination pagination = const ProfilePagination();
  final paginationRaw = map['pagination'];
  if (paginationRaw is Map) {
    pagination = ProfilePagination(
      type: paginationRaw['type']?.toString() ?? 'none',
      pageParam: paginationRaw['page_param']?.toString() ?? 'page',
      sizeParam: paginationRaw['size_param']?.toString() ?? 'per_page',
      pageSize: int.tryParse('${paginationRaw['page_size']}') ?? 500,
      cursorPath: paginationRaw['cursor_path']?.toString(),
    );
  }
  ProfileHttp http = const ProfileHttp();
  final httpRaw = map['http'];
  if (httpRaw is Map) {
    http = ProfileHttp(
      timeoutSeconds: int.tryParse('${httpRaw['timeout_seconds']}') ?? 20,
      retries: int.tryParse('${httpRaw['retries']}') ?? 2,
    );
  }

  final profile = DataSourceProfile(
    id: id,
    name: map['name']?.toString() ?? id,
    enabled: map['enabled'] == true,
    format: format,
    timezone: map['timezone']?.toString() ?? 'Europe/Istanbul',
    priority: int.tryParse('${map['priority']}') ?? 100,
    urlEnv: map['url_env']?.toString(),
    tokenEnv: map['token_env']?.toString(),
    rootPath: map['root_path']?.toString(),
    fieldMapping: fieldMapping,
    pagination: pagination,
    http: http,
  );
  if (!profile.timezoneKnown) {
    issues.add(
      "timezone '${profile.timezone}' için sabit UTC farkı tanımlı değil; "
      'offset içermeyen zaman değerleri olduğu gibi bırakılır',
    );
  }
  return ProfileParseResult(profile: profile, issues: issues);
}

/// JSON kökünden nokta ayrılmış yolu izleyerek kayıt listesini çıkarır.
List<Map<String, Object?>>? extractRowsByRootPath(
  Object? decoded,
  String? rootPath,
) {
  Object? cursor = decoded;
  if (rootPath != null && rootPath.trim().isNotEmpty) {
    for (final part in rootPath.split('.')) {
      if (cursor is Map && cursor.containsKey(part)) {
        cursor = cursor[part];
      } else {
        return null;
      }
    }
  }
  if (cursor is! List) return null;
  final rows = <Map<String, Object?>>[];
  for (final item in cursor) {
    if (item is Map) rows.add(Map<String, Object?>.from(item));
  }
  return rows;
}
