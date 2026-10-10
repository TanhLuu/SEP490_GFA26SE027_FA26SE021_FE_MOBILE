import 'auth_validators.dart';

/// Extract locally; never navigate to or send the pasted URL. IAM validates the token itself.
String? passwordResetTokenFromLink(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !uri.hasAuthority ||
      !{'https', 'http'}.contains(uri.scheme) ||
      uri.path != '/reset-password') {
    return null;
  }
  final List<String>? tokens;
  try {
    tokens = uri.queryParametersAll['token'];
  } on FormatException {
    return null;
  }
  if (tokens == null || tokens.length != 1 || AuthValidators.actionToken(tokens.single) != null) {
    return null;
  }
  return tokens.single;
}
