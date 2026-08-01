// Yönetici içe aktarma aracı (mobil uygulamanın parçası değildir).
//
// Tüm komut mantığı test edilebilir olması için
// lib/features/data_import/cli/import_cli.dart içindedir; bu dosya yalnızca
// gerçek dosya sistemi/HTTP erişimini bağlayan ince bir sarmalayıcıdır.
//
// Kullanım örnekleri için: dart run tool/import_duty_pharmacies.dart help
import 'dart:convert';
import 'dart:io';

import 'package:nobetci_eczanem/features/data_import/cli/import_cli.dart';

Future<void> main(List<String> args) async {
  final io = CliIo(
    readFile: (path) => File(path).readAsString(),
    fileExists: (path) => File(path).existsSync(),
    out: stdout.writeln,
    err: stderr.writeln,
    writeFile: (path, content) => File(path).writeAsString(content),
    environment: Platform.environment,
    listProfilePaths: () {
      final dir = Directory('config/data_sources');
      if (!dir.existsSync()) return const [];
      return [
        for (final entity in dir.listSync())
          if (entity is File && entity.path.endsWith('.yaml'))
            entity.path.replaceAll('\\', '/'),
      ]..sort();
    },
    httpPost: (url, token, payload, timeout) async {
      final client = HttpClient()..connectionTimeout = timeout;
      try {
        final request = await client.postUrl(Uri.parse(url)).timeout(timeout);
        request.headers.contentType = ContentType.json;
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        request.write(payload);
        final response = await request.close().timeout(timeout);
        final body = await response
            .transform(utf8.decoder)
            .join()
            .timeout(timeout);
        return (status: response.statusCode, body: body);
      } finally {
        client.close();
      }
    },
  );

  exit(await runImportCli(args, io));
}
