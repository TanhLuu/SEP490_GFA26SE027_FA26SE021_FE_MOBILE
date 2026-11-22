import 'app_failure.dart';

const _categoryMessages = <FailureCategory, String>{
  FailureCategory.validation: 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
  FailureCategory.unauthorized: 'Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại.',
  FailureCategory.forbidden: 'Bạn không có quyền thực hiện thao tác này.',
  FailureCategory.notFound: 'Không tìm thấy dữ liệu yêu cầu.',
  FailureCategory.conflict: 'Dữ liệu đã thay đổi hoặc đã tồn tại. Vui lòng thử lại.',
  FailureCategory.locked: 'Tài khoản đang tạm thời bị khóa. Vui lòng thử lại sau.',
  FailureCategory.rateLimited: 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
  FailureCategory.network: 'Không có kết nối mạng. Vui lòng kiểm tra lại.',
  FailureCategory.server: 'Máy chủ tạm thời bận. Vui lòng thử lại sau.',
  FailureCategory.unexpected: 'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.',
};

/// Generic, category-level copy. Features resolve code-specific messages first.
String failureMessage(AppFailure failure) => _categoryMessages[failure.category]!;
