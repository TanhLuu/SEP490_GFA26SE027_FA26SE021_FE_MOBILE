import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';

/// Community ProblemDetails carry only the HTTP status, so the status is the contract:
/// 403 not allowed (or VOTING disabled by Platform), 404 not found / hidden by scope,
/// 409 lifecycle / duplicate conflict, 503 a dependency is temporarily unavailable.
/// 401 is handled by the API client (one refresh, then sign-out).
final class CommunityCopy {
  const CommunityCopy({
    this.forbidden,
    this.notFound,
    this.conflict,
    this.validation,
    this.unavailable,
  });
  final String? forbidden;
  final String? notFound;
  final String? conflict;
  final String? validation;
  final String? unavailable;
}

const unavailableMessage =
    'Dịch vụ liên quan đang tạm thời gián đoạn. Dữ liệu chưa thay đổi — vui lòng thử lại sau ít phút.';

String communityMessage(AppFailure failure, [CommunityCopy copy = const CommunityCopy()]) {
  if (failure.code == 'TENANT_NOT_ACTIVE') {
    return 'Hiệp hội đang tạm ngưng. Nội dung cộng đồng sẽ mở lại khi hiệp hội hoạt động trở lại.';
  }
  if (failure.code == 'EVENT_PAYMENT_ALREADY_COLLECTED') {
    return 'Đã ghi nhận tiền thanh toán. Vui lòng liên hệ hiệp hội để được hỗ trợ hủy.';
  }
  if (failure.code == 'EVENT_PAYMENT_CANCELLATION_PENDING') {
    return 'Cổng thanh toán chưa xác nhận đóng giao dịch. Chỗ vẫn được giữ; vui lòng thử lại sau.';
  }
  if (failure.code == 'PAYER_ON_HOLD') {
    return 'Doanh nghiệp đang bị quản trị nền tảng đình chỉ nên chưa thể bắt đầu thanh toán mới.';
  }
  if (failure.code == 'EVENT_PAYMENT_HOLD_EXPIRED') {
    return 'Đã hết thời gian giữ chỗ. Tải lại trạng thái đăng ký.';
  }
  if (failure.statusCode == 503) return copy.unavailable ?? unavailableMessage;
  return switch (failure.category) {
    FailureCategory.forbidden => copy.forbidden ?? 'Doanh nghiệp không có quyền với mục này.',
    FailureCategory.notFound =>
      copy.notFound ?? 'Không tìm thấy mục này hoặc mục không hiển thị với doanh nghiệp.',
    FailureCategory.conflict =>
      copy.conflict ?? 'Trạng thái vừa thay đổi. Vui lòng tải lại và thử lại.',
    FailureCategory.validation =>
      copy.validation ?? 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
    _ => failureMessage(failure),
  };
}

const readerCopy = CommunityCopy(
  forbidden: 'Doanh nghiệp chưa có quyền đọc tin tức của hiệp hội này.',
  notFound: 'Bài viết không tồn tại hoặc không hiển thị với doanh nghiệp.',
);

const noticeCopy = CommunityCopy(
  notFound: 'Thông báo không tồn tại hoặc không gửi tới doanh nghiệp của bạn.',
);

const surveyCopy = CommunityCopy(
  forbidden:
      'Doanh nghiệp không thuộc đối tượng của khảo sát, hoặc tư cách hội viên chưa ở trạng thái hoạt động.',
  notFound: 'Khảo sát không tồn tại hoặc không còn mở.',
  conflict: 'Khảo sát đã đóng hoặc chưa đến thời gian nhận câu trả lời.',
  validation: 'Câu trả lời chưa hợp lệ. Kiểm tra các câu bắt buộc và định dạng số.',
);

const votingCopy = CommunityCopy(
  forbidden:
      'Doanh nghiệp không có quyền biểu quyết trong phiên này, hoặc hiệp hội chưa bật tính năng biểu quyết.',
  notFound: 'Không tìm thấy phiên biểu quyết.',
  conflict: 'Doanh nghiệp đã bỏ phiếu trong phiên này hoặc phiên không còn mở.',
  unavailable:
      'Không thể xác nhận tư cách biểu quyết lúc này. Phiếu chưa được ghi nhận — vui lòng thử lại sau.',
);

const eventCopy = CommunityCopy(
  forbidden: 'Doanh nghiệp không đủ điều kiện tham gia sự kiện này.',
  notFound: 'Sự kiện không tồn tại hoặc không hiển thị với doanh nghiệp.',
  conflict: 'Trạng thái đăng ký vừa thay đổi hoặc sự kiện không còn nhận thao tác này.',
  unavailable:
      'Không thể xác nhận tư cách hội viên lúc này. Chưa có thay đổi nào được ghi nhận — vui lòng thử lại sau.',
);

const membershipStatusLabels = {
  'ACTIVE': 'Hội viên đang hoạt động',
  'PENDING_FEE': 'Chờ đóng hội phí',
  'SUSPENDED': 'Tạm ngưng',
  'EXPIRED': 'Hết hạn',
  'CANCELLED': 'Đã chấm dứt',
};

const eventStatusLabels = {
  'PUBLISHED': 'Đã công bố',
  'OPEN': 'Đang nhận đăng ký',
  'CLOSED': 'Đã đóng đăng ký',
  'CANCELLED': 'Đã hủy',
  'COMPLETED': 'Đã kết thúc',
};
