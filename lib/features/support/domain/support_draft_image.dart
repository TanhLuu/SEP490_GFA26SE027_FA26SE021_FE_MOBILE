import 'dart:typed_data';

/// A local attachment, validated before its bytes are uploaded.
class SupportDraftImage {
  const SupportDraftImage(this.name, this.bytes);
  final String name;
  final Uint8List bytes;

  static const maxBytes = 2 * 1024 * 1024;
  static const types = {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
  };
  String get contentType => types[name.split('.').last.toLowerCase()] ?? '';
  static String? validate(String name, int size) {
    if (!types.containsKey(name.split('.').last.toLowerCase())) {
      return 'Loại tệp này không dùng được. Chỉ nhận PNG, JPEG hoặc WebP.';
    }
    if (size < 12 || size > maxBytes) return 'Mỗi ảnh phải có nội dung và không quá 2 MB.';
    return null;
  }
}
