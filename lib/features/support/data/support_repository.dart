import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import 'support_images.dart';
export '../../../core/network/request_id.dart' show newClientRequestId;

/// The business owner's support channel to BizConnect or a related association.
/// It stays available while the company is suspended, so the owner can ask for a review.
class SupportRepository {
  const SupportRepository(this.api);
  final ApiClient api;

  String _base(String company) =>
      '/platform-tenant/api/companies/${Uri.encodeComponent(company)}/support-requests';

  Future<List<Json>> list(String company, {int page = 1}) async => jsonRows(
    jsonObject(
      await api.get(_base(company), query: {'page': page, 'pageSize': 20}, authenticated: true),
    )['items'],
  );

  Future<List<Json>> recipients(String company) async =>
      jsonRows(await api.get('${_base(company)}/recipients', authenticated: true));

  Future<Json> create(
    String company,
    Json fields, {
    List<SupportDraftImage> images = const [],
  }) async {
    final body = {
      'subject': textOf(fields, 'subject').trim(),
      'description': textOf(fields, 'description').trim(),
      if (textOf(fields, 'recipientTenantId').isNotEmpty &&
          textOf(fields, 'recipientTenantId') != 'PLATFORM')
        'recipientTenantId': textOf(fields, 'recipientTenantId'),
    };
    if (images.isNotEmpty) {
      if (images.length > 3 ||
          images.any(
            (image) => SupportDraftImage.validate(image.name, image.bytes.length) != null,
          )) {
        throw const AppFailure(
          FailureCategory.validation,
          code: 'INVALID_SUPPORT_IMAGES',
          statusCode: 400,
        );
      }
      final form = FormData.fromMap({
        ...body,
        'files': [
          for (final image in images)
            MultipartFile.fromBytes(
              image.bytes,
              filename: image.name,
              contentType: DioMediaType.parse(image.contentType),
            ),
        ],
      });
      return jsonObject(await api.upload('${_base(company)}/with-files', form));
    }
    return jsonObject(
      await api.post(_base(company), body: body, authenticated: true, replayOnUnauthorized: false),
    );
  }

  Future<Uint8List> imageBytes(String company, String id, String attachmentId) => api.download(
    '${_base(company)}/${Uri.encodeComponent(id)}/attachments/${Uri.encodeComponent(attachmentId)}/download',
  );

  Future<Json> detail(String company, String id) async => jsonObject(
    await api.get('${_base(company)}/${Uri.encodeComponent(id)}', authenticated: true),
  );

  Future<List<Json>> messages(String company, String id) async => jsonRows(
    jsonObject(
      await api.get(
        '${_base(company)}/${Uri.encodeComponent(id)}/messages',
        query: {'page': 1, 'pageSize': 50},
        authenticated: true,
      ),
    )['items'],
  );

  /// `messages` (reply) or `reopen`. The client request id makes a retried send idempotent.
  Future<Json> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId,
  ) async => jsonObject(
    await api.post(
      '${_base(company)}/${Uri.encodeComponent(id)}/$action',
      body: {'clientRequestId': clientRequestId, 'version': version, 'body': body.trim()},
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
}
