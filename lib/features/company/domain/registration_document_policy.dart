/// File policy defaults mirror the upload contract; builds may tighten them with --dart-define.
abstract final class RegistrationDocumentPolicy {
  static const maxBytes = int.fromEnvironment(
    'REGISTRATION_DOCUMENT_MAX_BYTES',
    defaultValue: 10485760,
  );

  static const maxFiles = 20;
  static const maxFilesPerType = 5;
  static const types = {
    'pdf': 'application/pdf',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
  };
  static String validate(String name, int bytes) {
    if (!types.containsKey(name.split('.').last.toLowerCase())) {
      return 'REGISTRATION_DOCUMENT_TYPE_INVALID';
    }
    if (bytes <= 0 || bytes > maxBytes) return 'REGISTRATION_DOCUMENT_SIZE_INVALID';
    return '';
  }
}
