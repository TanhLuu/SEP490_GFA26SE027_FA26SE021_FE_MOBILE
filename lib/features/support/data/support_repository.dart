import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../domain/support_draft_image.dart';
import '../domain/support_models.dart';
import '../domain/support_repository.dart';
import 'support_mapping.dart';

export '../domain/support_models.dart';
export '../domain/support_repository.dart';

/// The business owner's support channel to BizConnect or a related association.
/// It stays available while the company is suspended, so the owner can ask for a review.
class ApiSupportRepository implements SupportRepository {
  const ApiSupportRepository(this.api);
  final ApiClient api;

  String _base(String company) =>
      '/platform-tenant/api/companies/${Uri.encodeComponent(company)}/support-requests';

  @override
  Future<SupportPage<SupportRequest>> list(String company, {int page = 1}) async => supportPage(
    await api.get(_base(company), query: {'page': page, 'pageSize': 20}, authenticated: true),
    supportRequest,
  );

  @override
  Future<List<SupportRecipient>> recipients(String company) async => jsonRows(
    await api.get('${_base(company)}/recipients', authenticated: true),
  ).map((row) => SupportRecipient(textOf(row, 'tenantId'), textOf(row, 'displayName'))).toList();

  @override
  Future<SupportRequest> create(
    String company,
    CreateSupportRequest fields, {
    List<SupportDraftImage> images = const [],
  }) async {
    final body = {
      'subject': fields.subject.trim(),
      'description': fields.description.trim(),
      if (fields.recipientTenantId.isNotEmpty && fields.recipientTenantId != 'PLATFORM')
        'recipientTenantId': fields.recipientTenantId,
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
      return supportRequest(await api.upload('${_base(company)}/with-files', form));
    }
    return supportRequest(
      await api.post(_base(company), body: body, authenticated: true, replayOnUnauthorized: false),
    );
  }

  @override
  Future<Uint8List> imageBytes(String company, String id, String attachmentId) => api.download(
    '${_base(company)}/${Uri.encodeComponent(id)}/attachments/${Uri.encodeComponent(attachmentId)}/download',
  );

  @override
  Future<SupportRequest> detail(String company, String id) async => supportRequest(
    await api.get('${_base(company)}/${Uri.encodeComponent(id)}', authenticated: true),
  );

  @override
  Future<SupportPage<SupportMessage>> messages(String company, String id, {int page = 1}) async =>
      supportPage(
        await api.get(
          '${_base(company)}/${Uri.encodeComponent(id)}/messages',
          query: {'page': page, 'pageSize': 20},
          authenticated: true,
        ),
        supportMessage,
      );

  @override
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

  /// `messages` (reply; a resolved request is closed for good). The client request id makes a retried
  /// send idempotent.
  @override
  Future<void> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId, {
    List<String> attachmentIds = const [],
  }) async {
    jsonObject(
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
}
