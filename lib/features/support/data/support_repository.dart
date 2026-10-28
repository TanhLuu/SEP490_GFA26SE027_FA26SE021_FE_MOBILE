import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import 'support_images.dart';
export '../../../core/network/request_id.dart' show newClientRequestId;

class SupportPage {
  const SupportPage(this.items, this.page, this.pageSize, this.total);
  factory SupportPage.fromJson(Object? value) {
    final row = jsonObject(value);
    return SupportPage(
      jsonRows(row['items']),
      row['page'] as int,
      row['pageSize'] as int,
      (row['total'] ?? row['totalCount']) as int,
    );
  }
  final List<Json> items;
  final int page, pageSize, total;
  bool get hasMore => page * pageSize < total;
}

/// The business owner's support channel to BizConnect or a related association.
/// It stays available while the company is suspended, so the owner can ask for a review.
class SupportRepository {
  const SupportRepository(this.api);
  final ApiClient api;

  String _base(String company) =>
      '/platform-tenant/api/companies/${Uri.encodeComponent(company)}/support-requests';

  Future<SupportPage> list(String company, {int page = 1}) async => SupportPage.fromJson(
    await api.get(_base(company), query: {'page': page, 'pageSize': 20}, authenticated: true),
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

  Future<SupportPage> messages(String company, String id, {int page = 1}) async =>
      SupportPage.fromJson(
        await api.get(
          '${_base(company)}/${Uri.encodeComponent(id)}/messages',
          query: {'page': page, 'pageSize': 20},
          authenticated: true,
        ),
      );

  Future<String> uploadImage(String company, String id, SupportDraftImage image) async {
    if (SupportDraftImage.validate(image.name, image.bytes.length) != null) {
      throw const AppFailure(FailureCategory.validation, code: 'INVALID_SUPPORT_IMAGES');
    }
    final attachment = jsonObject(
      await api.upload(
        '${_base(company)}/${Uri.encodeComponent(id)}/attachments',
        FormData.fromMap({
          'file': MultipartFile.fromBytes(
            image.bytes,
            filename: image.name,
            contentType: DioMediaType.parse(image.contentType),
          ),
        }),
      ),
    );
    final attachmentId = textOf(attachment, 'attachmentId');
    if (attachmentId.isEmpty) throw const AppFailure(FailureCategory.unexpected);
    return attachmentId;
  }

  /// `messages` (reply) or `reopen`. The client request id makes a retried send idempotent.
  Future<Json> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId, {
    List<String> attachmentIds = const [],
  }) async => jsonObject(
    await api.post(
      '${_base(company)}/${Uri.encodeComponent(id)}/$action',
      body: {
        'clientRequestId': clientRequestId,
        'version': version,
        'body': body.trim(),
        'attachmentIds': attachmentIds,
      },
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
}
