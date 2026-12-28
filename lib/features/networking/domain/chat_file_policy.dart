abstract final class ChatFilePolicy {
  static const imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];
  static const documentExtensions = ['doc', 'docx', 'pdf'];
  static const typeMessage =
      'Loại tệp này không dùng được. Chỉ nhận ảnh PNG, JPEG, WebP, Word (.doc, .docx) hoặc PDF.';
  static const sizeMessage = 'Tệp phải có nội dung và không quá 10 MB.';
  static String? validate(String name, int size) {
    if (!RegExp(r'\.(png|jpe?g|webp|docx?|pdf)$', caseSensitive: false).hasMatch(name)) {
      return typeMessage;
    }
    if (size == 0 || size > 10 * 1024 * 1024) return sizeMessage;
    return null;
  }
}
