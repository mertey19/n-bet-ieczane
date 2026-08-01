import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/data_import/data/parsers/csv_table_parser.dart';

void main() {
  group('parseCsv', () {
    test('basit satırları ayrıştırır', () {
      final rows = parseCsv('a,b,c\n1,2,3');
      expect(rows, [
        ['a', 'b', 'c'],
        ['1', '2', '3'],
      ]);
    });

    test('tırnaklı alanda virgül ve satır sonu korunur', () {
      final rows = parseCsv('name,address\nEczane,"Sokak No:1, Kat 2"\n');
      expect(rows[1][1], 'Sokak No:1, Kat 2');
    });

    test('çift tırnak kaçışı çözülür', () {
      final rows = parseCsv('a\n"de ""mo"" metin"');
      expect(rows[1][0], 'de "mo" metin');
    });

    test('CRLF satır sonları desteklenir', () {
      final rows = parseCsv('a,b\r\n1,2\r\n');
      expect(rows, hasLength(2));
    });

    test('boş satırlar atlanır', () {
      final rows = parseCsv('a,b\n\n1,2\n   \n');
      expect(rows, hasLength(3 - 1));
    });
  });

  group('parseCsvWithHeader', () {
    test('başlıkları küçük harfe çevirip map üretir', () {
      final rows = parseCsvWithHeader('Name,CITY\nMerkez,Ankara');
      expect(rows.single, {'name': 'Merkez', 'city': 'Ankara'});
    });

    test('eksik hücreler boş string olur', () {
      final rows = parseCsvWithHeader('a,b,c\n1,2');
      expect(rows.single, {'a': '1', 'b': '2', 'c': ''});
    });

    test('boş içerik boş liste döner', () {
      expect(parseCsvWithHeader(''), isEmpty);
    });
  });
}
