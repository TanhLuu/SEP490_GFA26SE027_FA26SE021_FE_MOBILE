import 'app_failure.dart';

const notFoundMessage = 'Không tìm thấy mục này hoặc bạn không có quyền xem.';

/// Shared ending of every "this record has changed" message; put the record's name in front.
const changedNotice =
    'đã thay đổi hoặc không còn phù hợp. Vui lòng xem lại thông tin mới nhất rồi thử lại.';

const _categoryMessages = <FailureCategory, String>{
  FailureCategory.validation: 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
  FailureCategory.unauthorized: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
  FailureCategory.forbidden: 'Bạn không có quyền thực hiện thao tác này.',
  FailureCategory.notFound: notFoundMessage,
  FailureCategory.conflict: 'Dữ liệu $changedNotice',
  FailureCategory.locked: 'Tài khoản đang tạm thời bị khóa. Vui lòng thử lại sau.',
  FailureCategory.rateLimited: 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
  FailureCategory.network: 'Mất kết nối mạng. Vui lòng kiểm tra lại.',
  FailureCategory.server: 'Đã xảy ra lỗi hệ thống. Vui lòng thử lại sau.',
  FailureCategory.unexpected: 'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.',
};

/// Generic, category-level copy. Features resolve code-specific messages first.
String failureMessage(AppFailure failure) => _categoryMessages[failure.category]!;
