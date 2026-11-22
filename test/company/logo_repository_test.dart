import 'dart:typed_data';

import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens extends Fake implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-token';
}

void main() {
  test(
    'logo upload, removal and read use their Gateway contracts without replaying writes',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: options.method == 'GET' ? <int>[1, 2, 3] : null,
              ),
            );
          },
        ),
      );
      final api = ApiClient(baseUrl: 'https://gateway.test', dio: dio)..tokens = _Tokens();
      final repository = ApiCompanyRepository(api);
      await repository.uploadLogo('company-a', 'logo.png', Uint8List.fromList([1, 2, 3]));
      await repository.removeLogo('company-a');
      expect(await repository.logo('company-a'), [1, 2, 3]);
      expect(requests.map((r) => r.method), ['PUT', 'DELETE', 'GET']);
      for (final request in requests) {
        expect(request.path, '/company-membership/api/companies/company-a/logo');
        expect(request.headers['Authorization'], 'Bearer test-token');
      }
      final upload = (requests.first.data as FormData).files.single;
      expect(upload.key, 'file');
      expect(upload.value.filename, 'logo.png');
      expect(upload.value.contentType.toString(), 'image/png');
      expect(upload.value.length, 3);
    },
  );
}
