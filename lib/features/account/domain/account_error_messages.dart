import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';
import '../../auth/domain/auth_error_messages.dart';

/// Vietnamese copy for IAM codes returned by the self-service endpoints. Falls back to the shared
/// auth/category messages, so screens never parse ProblemDetails themselves.
const _accountMessages = <String, String>{
  'CURRENT_PASSWORD_INVALID': 'Mật khẩu hiện tại không đúng.',
  'PASSWORD_UNCHANGED': 'Mật khẩu mới phải khác mật khẩu hiện tại.',
  'ACCOUNT_NOT_ELIGIBLE': 'Tài khoản hiện không thể thực hiện thao tác này.',
  'RESOURCE_NOT_FOUND': notFoundMessage,
  'MFA_ALREADY_ENABLED': 'Xác thực hai lớp đã được bật cho tài khoản.',
  'MFA_NOT_ENABLED': 'Xác thực hai lớp chưa được bật.',
  'MFA_SETUP_NOT_FOUND': 'Phiên thiết lập đã hết hạn. Vui lòng bắt đầu lại.',
  'MFA_REAUTHENTICATION_REQUIRED': 'Vui lòng xác minh lại bằng mã từ ứng dụng xác thực.',
  'MFA_REQUIRED_BY_POLICY':
      'Không thể tắt xác thực hai lớp vì tài khoản của bạn bắt buộc sử dụng tính năng này.',
  'RATE_LIMITED': 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
};

String accountFailureMessage(AppFailure failure) =>
    _accountMessages[failure.code] ?? authFailureMessage(failure);
