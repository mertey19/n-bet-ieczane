/// Türkçe'ye duyarlı küçük harfe çevirme.
///
/// Dart'ın `toLowerCase()` metodu 'I'yı 'i' yapar; Türkçe'de doğrusu 'ı'dır,
/// 'İ' de 'i' olmalıdır. Arama ve sıralama bu yardımcıyla yapılır.
String toLowerCaseTr(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    switch (rune) {
      case 0x49: // I
        buffer.write('ı');
      case 0x130: // İ
        buffer.write('i');
      default:
        buffer.write(String.fromCharCode(rune).toLowerCase());
    }
  }
  return buffer.toString();
}

/// Türkçe'ye duyarlı büyük harfe çevirme.
///
/// Dart'ın `toUpperCase()` metodu 'i'yi 'I' yapar; Türkçe'de doğrusu 'İ'dir,
/// 'ı' da 'I' olmalıdır. Büyük harfli bölüm etiketleri bu yardımcıyla yazılır.
String toUpperCaseTr(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    switch (rune) {
      case 0x69: // i
        buffer.write('İ');
      case 0x131: // ı
        buffer.write('I');
      default:
        buffer.write(String.fromCharCode(rune).toUpperCase());
    }
  }
  return buffer.toString();
}

/// Türkçe'ye duyarlı, büyük/küçük harf bağımsız "içerir" denetimi.
bool containsTr(String haystack, String needle) {
  return toLowerCaseTr(haystack).contains(toLowerCaseTr(needle));
}

/// Türkçe alfabe sırasına yaklaşan büyük/küçük harf bağımsız karşılaştırma.
int compareTr(String a, String b) {
  const alphabet = 'abcçdefgğhıijklmnoöprsştuüvyz';
  final lowerA = toLowerCaseTr(a);
  final lowerB = toLowerCaseTr(b);
  final minLength = lowerA.length < lowerB.length
      ? lowerA.length
      : lowerB.length;
  for (var i = 0; i < minLength; i++) {
    final indexA = alphabet.indexOf(lowerA[i]);
    final indexB = alphabet.indexOf(lowerB[i]);
    // Alfabe dışı karakterler (rakam, boşluk) kod noktasına göre karşılaştırılır.
    if (indexA == -1 || indexB == -1) {
      final diff = lowerA.codeUnitAt(i).compareTo(lowerB.codeUnitAt(i));
      if (diff != 0) return diff;
      continue;
    }
    if (indexA != indexB) return indexA.compareTo(indexB);
  }
  return lowerA.length.compareTo(lowerB.length);
}
