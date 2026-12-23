import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../core/error/app_failure.dart';
import '../domain/registration_document_policy.dart';

/// Files the owner picked for one document type, checked before any upload.
final class PickedDocuments {
  const PickedDocuments(this.files, this.skipped);
  final List<(String name, Uint8List bytes)> files;

  /// Files left out because the document type has no room for them.
  final int skipped;
}

/// Lets the owner pick several PDF/PNG/JPEG files at once (both sides of an ID card, every page of a licence),
/// keeping at most [room] of them.
Future<PickedDocuments> pickDocumentFiles(int room) async {
  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: RegistrationDocumentPolicy.types.keys.toList(),
  );
  final kept = picked.take(room).toList();
  final files = <(String, Uint8List)>[];
  for (final file in kept) {
    final invalid = RegistrationDocumentPolicy.validate(file.name, await file.length() ?? 0);
    if (invalid.isNotEmpty) {
      throw AppFailure(FailureCategory.validation, code: invalid, statusCode: 400);
    }
    files.add((file.name, await file.readAsBytes()));
  }
  return PickedDocuments(files, picked.length - kept.length);
}

/// Some of the chosen files were not sent. [replaced]: the case was closed or replaced on another device.
String partialUploadMessage(int uploaded, int total, {bool replaced = false}) =>
    'Đã tải $uploaded/$total tệp.${replaced ? ' Hồ sơ vừa được đóng hoặc thay đổi ở nơi khác. Hãy kiểm tra lại trước khi tải tiếp.' : ''}';

String skippedDocumentsMessage(int uploaded, int skipped) =>
    'Hồ sơ nhận tối đa ${RegistrationDocumentPolicy.maxFiles} tệp, mỗi loại tối đa ${RegistrationDocumentPolicy.maxFilesPerType} tệp. '
    'Đã tải $uploaded tệp, bỏ qua $skipped tệp còn lại.';
