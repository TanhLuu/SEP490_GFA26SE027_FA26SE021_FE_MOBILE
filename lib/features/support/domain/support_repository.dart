import 'dart:typed_data';

import 'support_draft_image.dart';
import 'support_models.dart';

abstract interface class SupportRepository {
  Future<SupportPage<SupportRequest>> list(String company, {int page = 1});
  Future<List<SupportRecipient>> recipients(String company);
  Future<SupportRequest> create(
    String company,
    CreateSupportRequest fields, {
    List<SupportDraftImage> images = const [],
  });
  Future<SupportRequest> detail(String company, String id);
  Future<SupportPage<SupportMessage>> messages(String company, String id, {int page = 1});
  Future<Uint8List> imageBytes(String company, String id, String attachmentId);
  Future<String> uploadImage(String company, String id, SupportDraftImage image);
  Future<void> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId, {
    List<String> attachmentIds = const [],
  });
}
