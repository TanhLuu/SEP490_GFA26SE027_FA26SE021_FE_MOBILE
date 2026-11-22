abstract final class ChatFilePolicy {
  static const imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];
  static const documentExtensions = ['doc', 'docx', 'pdf'];
  static String? validate(String name, int size) {
    if (!RegExp(r'\.(png|jpe?g|webp|docx?|pdf)$', caseSensitive: false).hasMatch(name)) {
      return 'Chỉ gửi ảnh PNG/JPEG/WebP, Word (.doc/.docx) hoặc PDF.';
    }
    if (size == 0) return 'Không thể gửi tệp rỗng.';
    if (size > 10 * 1024 * 1024) return 'Mỗi tệp tối đa 10 MB.';
    return null;
  }
}
