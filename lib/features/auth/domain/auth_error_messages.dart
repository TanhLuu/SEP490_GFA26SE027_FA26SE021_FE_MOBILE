import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';

/// Vietnamese copy for IAM ProblemDetails `code` values (same wording as the Web client).
const _codeMessages = <String, String>{
  'INVALID_CREDENTIALS': 'Email hoặc mật khẩu không đúng.',
  'EMAIL_VERIFICATION_REQUIRED':
      'Tài khoản chưa xác thực email. Vui lòng xác thực trước khi đăng nhập.',
  'ACCOUNT_LOCKED': 'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.',
  'ACCOUNT_TEMPORARILY_LOCKED':
      'Tài khoản tạm thời bị khóa do đăng nhập sai nhiều lần. Vui lòng thử lại sau.',
  'ACCOUNT_SUSPENDED': 'Tài khoản đang bị tạm ngưng. Vui lòng liên hệ quản trị viên.',
  'WEB_ONLY_ACCOUNT':
      'Tài khoản quản trị (quản trị nền tảng, quản trị hoặc nhân sự hiệp hội) chỉ đăng nhập trên trang web BizConnect. Ứng dụng này dành cho doanh nghiệp.',
  'ACCOUNT_DEACTIVATED': 'Tài khoản đã ngừng hoạt động.',
  'DEVICE_REVOKED': 'Thiết bị này đã bị thu hồi quyền truy cập.',
  'EMAIL_ALREADY_REGISTERED': 'Email này đã được sử dụng để đăng ký.',
  'INVALID_EMAIL': 'Email không hợp lệ.',
  'INVALID_DISPLAY_NAME': 'Họ và tên không hợp lệ.',
  'INVALID_PHONE': 'Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng 0.',
  'PASSWORD_UNCHANGED': 'Mật khẩu mới phải khác mật khẩu tạm.',
  'PASSWORD_TOO_SHORT': 'Mật khẩu quá ngắn.',
  'PASSWORD_TOO_LONG': 'Mật khẩu quá dài.',
  'PASSWORD_REQUIRES_UPPERCASE': 'Mật khẩu cần có chữ in hoa.',
  'PASSWORD_REQUIRES_LOWERCASE': 'Mật khẩu cần có chữ thường.',
  'PASSWORD_REQUIRES_DIGIT': 'Mật khẩu cần có chữ số.',
  'PASSWORD_REQUIRES_NON_ALPHANUMERIC': 'Mật khẩu cần có ký tự đặc biệt.',
  'INVALID_ACTION_TOKEN': 'Mã không hợp lệ, đã được sử dụng hoặc đã hết hạn.',
  'MFA_INVALID_CODE': 'Mã xác thực không đúng. Vui lòng thử lại.',
  'INVALID_VERIFICATION_CODE':
      'Mã xác minh không đúng hoặc đã hết hạn. Kiểm tra lại email, hoặc bấm "Gửi lại mã".',
  'VERIFICATION_CODE_LOCKED':
      'Bạn đã nhập sai mã quá 5 lần nên mã này không còn dùng được. Bấm "Gửi lại mã" để nhận mã mới.',
  'MFA_CODE_REPLAYED': 'Mã này đã được sử dụng. Vui lòng chờ mã mới.',
  'MFA_RECOVERY_CODE_INVALID': 'Mã khôi phục không đúng hoặc đã được sử dụng.',
  'MFA_CHALLENGE_INVALID': 'Phiên xác thực đã hết hạn. Vui lòng đăng nhập lại.',
  'MFA_CHALLENGE_ALREADY_COMPLETED': 'Phiên xác thực đã được hoàn tất. Vui lòng đăng nhập lại.',
  'VALIDATION_ERROR': 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
};

/// Shown when IAM requires MFA enrollment at login. Mobile does not enroll factors; this states the
/// required action without inferring the account's role.
const mfaEnrollmentOnWebMessage =
    'Tài khoản của bạn cần thiết lập xác thực hai lớp trên BizConnect Web trước khi đăng nhập '
    'ứng dụng di động.';

const terminalChallengeCodes = {'MFA_CHALLENGE_INVALID', 'MFA_CHALLENGE_ALREADY_COMPLETED'};

String authFailureMessage(AppFailure failure) =>
    _codeMessages[failure.code] ?? failureMessage(failure);

enum AuthField { email, password, displayName, phone }

/// IAM validation codes that describe a single form field, so the message renders inline.
AuthField? fieldForFailure(AppFailure failure) {
  final code = failure.code;
  if (code == null) return null;
  if (code == 'INVALID_EMAIL' || code == 'EMAIL_ALREADY_REGISTERED') return AuthField.email;
  if (code == 'INVALID_DISPLAY_NAME') return AuthField.displayName;
  if (code == 'INVALID_PHONE') return AuthField.phone;
  if (code.startsWith('PASSWORD_')) return AuthField.password;
  return null;
}
