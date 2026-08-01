/// Bağımlılıksız, tırnak (RFC 4180) destekli küçük CSV ayrıştırıcı.
///
/// Desteklenenler: `"` ile sarılmış alanlar, alan içinde virgül ve satır
/// sonu, `""` ile kaçırılmış tırnak, CRLF/LF satır sonları.
library;

/// CSV metnini satır listelerine ayırır.
List<List<String>> parseCsv(String content) {
  final rows = <List<String>>[];
  var field = StringBuffer();
  var row = <String>[];
  var inQuotes = false;
  var i = 0;

  void endField() {
    row.add(field.toString());
    field = StringBuffer();
  }

  void endRow() {
    endField();
    // Tamamen boş satırlar atlanır.
    if (row.length > 1 || row.first.trim().isNotEmpty) rows.add(row);
    row = <String>[];
  }

  while (i < content.length) {
    final char = content[i];
    if (inQuotes) {
      if (char == '"') {
        final isEscapedQuote = i + 1 < content.length && content[i + 1] == '"';
        if (isEscapedQuote) {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(char);
      i++;
      continue;
    }
    switch (char) {
      case '"':
        inQuotes = true;
        i++;
      case ',':
        endField();
        i++;
      case '\r':
        if (i + 1 < content.length && content[i + 1] == '\n') i++;
        endRow();
        i++;
      case '\n':
        endRow();
        i++;
      default:
        field.write(char);
        i++;
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

/// Başlık satırlı CSV'yi map listesine çevirir. Başlıklar küçük harfe
/// çevrilir ve boşlukları kırpılır; eksik hücreler boş string olur.
List<Map<String, Object?>> parseCsvWithHeader(String content) {
  final rows = parseCsv(content);
  if (rows.isEmpty) return const [];
  final header = [for (final column in rows.first) column.trim().toLowerCase()];
  return [
    for (final row in rows.skip(1))
      {
        for (var index = 0; index < header.length; index++)
          header[index]: index < row.length ? row[index] : '',
      },
  ];
}
