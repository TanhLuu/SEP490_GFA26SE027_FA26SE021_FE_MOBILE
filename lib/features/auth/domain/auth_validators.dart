/// Client checks mirroring IAM AccountValidation / PasswordPolicy defaults (same semantics as Web).
/// They return a Vietnamese message or null; IAM stays authoritative.
abstract final class AuthValidators {
  static const passwordMinLength = 10;
  static const passwordMaxLength = 128;
  static const _emailMaxLength = 320;
  static const _displayNameMaxLength = 150;
  static const _phoneMaxLength = 10;

  /// IAM trims and lower-cases emails.
  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static String? email(String? value) {
    final email = normalizeEmail(value ?? '');
    if (email.isEmpty) return 'Vui lòng nhập email.';
    if (email.length > _emailMaxLength || !RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(email)) {
      return 'Email không hợp lệ.';
    }
    return null;
  }

  static String? displayName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Vui lòng nhập họ và tên.';
    if (RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(name)) return 'Họ và tên chứa ký tự không hợp lệ.';
    if (name.length > _displayNameMaxLength) {
      return 'Họ và tên tối đa $_displayNameMaxLength ký tự.';
    }
    return null;
  }

  static String? phone(String? value) {
    final phone = (value ?? '').trim();
    return phone.isNotEmpty &&
            (phone.length != _phoneMaxLength || !RegExp(r'^0[0-9]{9}$').hasMatch(phone))
        ? 'Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng 0.'
        : null;
  }

  static String? loginPassword(String? value) =>
      (value ?? '').isEmpty ? 'Vui lòng nhập mật khẩu.' : null;

  /// Same character classes as IAM: ASCII upper/lower/digit; symbol = not letter, digit or space.
  static List<PasswordRule> passwordRules(String password) => [
    PasswordRule(
      'Từ $passwordMinLength đến $passwordMaxLength ký tự',
      password.length >= passwordMinLength && password.length <= passwordMaxLength,
    ),
    PasswordRule('Có chữ in hoa (A–Z)', RegExp('[A-Z]').hasMatch(password)),
    PasswordRule('Có chữ thường (a–z)', RegExp('[a-z]').hasMatch(password)),
    PasswordRule('Có chữ số (0–9)', RegExp('[0-9]').hasMatch(password)),
    PasswordRule(
      'Có ký tự đặc biệt',
      RegExp(r'[^\p{L}\p{Nd}\s]', unicode: true).hasMatch(password),
    ),
  ];

  static String? newPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Vui lòng nhập mật khẩu.';
    return passwordRules(password).every((rule) => rule.met)
        ? null
        : 'Mật khẩu chưa đáp ứng đủ yêu cầu bên dưới.';
  }

  static String? confirmation(String? password, String? confirmation) {
    if ((confirmation ?? '').isEmpty) return 'Vui lòng nhập lại mật khẩu.';
    return confirmation == password ? null : 'Mật khẩu nhập lại không khớp.';
  }

  static String? totpCode(String? value) {
    final code = (value ?? '').trim();
    if (code.isEmpty) return 'Vui lòng nhập mã xác thực.';
    return RegExp(r'^\d{6}$').hasMatch(code) ? null : 'Mã xác thực gồm 6 chữ số.';
  }

  static String? recoveryCode(String? value) =>
      (value ?? '').trim().isEmpty ? 'Vui lòng nhập mã khôi phục.' : null;

  /// IAM verification / reset tokens are 43-character base64url strings.
  static String? actionToken(String? value) {
    final token = (value ?? '').trim();
    if (token.isEmpty) return 'Vui lòng nhập mã từ email.';
    return RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)
        ? null
        : 'Mã không hợp lệ. Vui lòng kiểm tra lại.';
  }
}

class PasswordRule {
  const PasswordRule(this.label, this.met);
  final String label;
  final bool met;
}
