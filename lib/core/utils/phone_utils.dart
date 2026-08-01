/// Numaranın aranabilir ana bölümünü döndürür.
///
/// "0312 000 00 00 dahili 12", "0312 000 00 00 / 113" gibi girdilerde
/// dahili/ek bölüm atılır; yalnızca ana numara aranır.
String primaryPhoneSegment(String raw) {
  final lower = raw.toLowerCase();
  for (final separator in const ['dahili', 'dhl', '/', ';', ',', ' ext']) {
    final index = lower.indexOf(separator);
    // En az bir numara gövdesi kalması için çok baştaki ayraçlar yok sayılır.
    if (index > 6) return raw.substring(0, index).trim();
  }
  return raw.trim();
}

/// Telefon numarasından rakam dışı karakterleri ayıklar; baştaki `+` korunur.
String normalizePhoneNumber(String raw) {
  final trimmed = raw.trim();
  final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  return trimmed.startsWith('+') ? '+$digits' : digits;
}

/// Türkiye numaralarını okunur biçimde yazar.
///
/// `03124547610`  -> `0312 454 76 10`
/// `+903124547610` -> `+90 312 454 76 10`
/// Tanınmayan biçimler olduğu gibi döner (veri uydurulmaz).
String formatPhoneNumber(String raw) {
  final normalized = normalizePhoneNumber(raw);
  if (normalized.isEmpty) return raw.trim();

  String? national;
  String prefix = '';
  if (normalized.startsWith('+90') && normalized.length == 13) {
    national = '0${normalized.substring(3)}';
    prefix = '+90 ';
  } else if (normalized.startsWith('0') && normalized.length == 11) {
    national = normalized;
  }
  if (national == null) return raw.trim();

  final area = national.substring(1, 4);
  final part1 = national.substring(4, 7);
  final part2 = national.substring(7, 9);
  final part3 = national.substring(9, 11);
  final formatted = prefix.isEmpty
      ? '0$area $part1 $part2 $part3'
      : '$prefix$area $part1 $part2 $part3';
  return formatted;
}
