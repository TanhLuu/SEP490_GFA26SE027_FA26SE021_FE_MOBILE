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
    return 'Hiệp hội đang tạm đình chỉ hoặc đã đóng. Nội dung cộng đồng chỉ mở khi hiệp hội hoạt động.';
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
  final refusal = _communityRefusals[failure.code];
  if (refusal != null) return refusal;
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

const _communityRefusals = {
  'TENANT_PAYMENT_CONFIGURATION_NOT_AVAILABLE':
      'Hiệp hội chưa bật tài khoản nhận tiền nên chưa đăng ký được sự kiện có phí. Vui lòng liên hệ hiệp hội.',
  'EVENT_ROLE_NOT_ALLOWED': 'Chỉ chủ doanh nghiệp mới có thể tham gia sự kiện.',
  'EVENT_COMPANY_UNAVAILABLE': 'Doanh nghiệp chưa đủ điều kiện hoạt động để tham gia sự kiện.',
  'EVENT_MEMBERS_ONLY': 'Sự kiện này chỉ dành cho hội viên đang hoạt động.',
  'EVENT_REGISTRATION_OWNER_REQUIRED': 'Chỉ tài khoản đã đăng ký mới có thể điểm danh.',
  'EVENT_INVALID_VENUE_CODE':
      'Mã điểm danh không hợp lệ hoặc đã hết hạn. Hãy quét mã mới của sự kiện.',
  'SURVEY_ROLE_NOT_ALLOWED': 'Chỉ chủ doanh nghiệp mới có thể tham gia khảo sát.',
  'SURVEY_COMPANY_UNAVAILABLE': 'Doanh nghiệp chưa đủ điều kiện hoạt động để tham gia khảo sát.',
  'SURVEY_MEMBERSHIP_REQUIRED': 'Bạn cần tư cách hội viên đang hoạt động để tham gia khảo sát.',
  'SURVEY_NOT_IN_AUDIENCE': 'Doanh nghiệp của bạn không thuộc đối tượng của khảo sát này.',
  'VOTING_DISABLED': 'Hiệp hội hiện chưa bật tính năng biểu quyết theo gói nền tảng.',
  'VOTING_ROLE_NOT_ALLOWED': 'Chỉ chủ doanh nghiệp hội viên mới được bỏ phiếu.',
  'VOTING_MEMBERSHIP_REQUIRED':
      'Doanh nghiệp chưa có tư cách hội viên còn hiệu lực trong hiệp hội này.',
  'VOTING_NOT_ELIGIBLE':
      'Doanh nghiệp không có trong danh sách cử tri của phiên này. Danh sách được chốt lúc phiên bắt đầu, từ các hội viên còn hiệu lực khi đó.',
};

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
  conflict: 'Trạng thái phiên vừa thay đổi. Vui lòng kiểm tra lại trước khi bỏ phiếu.',
  unavailable: 'Chưa thể xác nhận trạng thái biểu quyết. Vui lòng thử lại sau.',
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
  'CANCELLING': 'Đang hủy',
  'PUBLISHED': 'Đã công bố',
  'OPEN': 'Đang nhận đăng ký',
  'CLOSED': 'Đã đóng đăng ký',
  'CANCELLED': 'Đã hủy',
  'COMPLETED': 'Đã kết thúc',
};
