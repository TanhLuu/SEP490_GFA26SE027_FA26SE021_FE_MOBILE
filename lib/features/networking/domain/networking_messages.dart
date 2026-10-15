import '../../../core/error/app_failure.dart';
import '../../community/domain/community_messages.dart';

/// B2B ProblemDetails carry a stable `code`; the known ones get specific copy and everything else
/// falls back to the HTTP status. 401 is handled by the API client (one refresh, then sign-out).
const _codeMessages = {
  'MEMBERSHIP_BENEFIT_LIMIT_REACHED':
      'Đã hết hạn mức của gói hội viên. Liên hệ hiệp hội để nâng cấp hoặc gia hạn.',
  'MEMBERSHIP_BENEFIT_NOT_INCLUDED': 'Gói hội viên chưa bao gồm quyền lợi này.',
  'MEMBERSHIP_NOT_ACTIVE': 'Kỳ hội viên chưa có hiệu lực. Vui lòng mua hoặc gia hạn gói.',
  'MEMBERSHIP_BENEFIT_UNAVAILABLE': 'Chưa kiểm tra được hạn mức. Vui lòng thử lại sau.',
  'MEMBERSHIP_BENEFIT_TENANT_REQUIRED': 'Chọn hiệp hội để áp dụng hạn mức.',
  'B2B_PACKAGE_DISABLED': 'Gói dịch vụ của hiệp hội chưa bật giao thương B2B.',
  'RECOMMENDATION_REFRESH_FAILED': 'Chưa cập nhật được gợi ý. Hệ thống sẽ tự thử lại.',
  'RECOMMENDED_COMPANY_NOT_FOUND': 'Không tìm thấy doanh nghiệp được gợi ý.',
  'INVALID_RECOMMENDED_COMPANY': 'Doanh nghiệp được chọn không hợp lệ.',
  'ELIGIBLE_TENANT_MEMBERSHIP_REQUIRED':
      'Doanh nghiệp cần là hội viên đang hoạt động của hiệp hội này để dùng mạng lưới giao thương.',
  'ACTIVE_COMPANY_PROJECTION_REQUIRED':
      'Doanh nghiệp chưa ở trạng thái hoạt động trên mạng lưới giao thương.',
  'SAME_TENANT_MEMBERSHIP_REQUIRED':
      'Hai doanh nghiệp cần cùng là hội viên đang hoạt động của hiệp hội này.',
  'ELIGIBLE_TARGET_COMPANY_REQUIRED':
      'Doanh nghiệp được chọn chưa đủ điều kiện kết nối trong hiệp hội này.',
  'CONNECTION_PAIR_ALREADY_PENDING': 'Đã có một yêu cầu kết nối đang chờ giữa hai doanh nghiệp.',
  'CONNECTION_VERSION_CONFLICT': 'Kết nối vừa thay đổi. Dữ liệu mới nhất đã được tải lại.',
  'CONNECTION_STATE_CONFLICT': 'Trạng thái kết nối không cho phép thao tác này.',
  'INVALID_CONNECTION_TRANSITION': 'Trạng thái kết nối không cho phép thao tác này.',
  'CONNECTION_RECIPIENT_REQUIRED':
      'Chỉ doanh nghiệp nhận lời mời mới có thể chấp nhận hoặc từ chối.',
  'CONNECTION_REOPEN_POLICY_REQUIRED':
      'Kết nối này đã kết thúc và không thể mở lại theo quy định hiện tại.',
  'MESSAGING_RELATIONSHIP_NOT_ACTIVE': 'Chỉ trao đổi được khi hai doanh nghiệp đang kết nối.',
  'MEETING_CONNECTED_CONNECTION_REQUIRED': 'Chỉ đặt lịch hẹn khi hai doanh nghiệp đang kết nối.',
  'MEETING_BOTH_COMPANIES_REQUIRED': 'Lịch hẹn cần người đại diện của cả hai doanh nghiệp.',
  'INVALID_OR_DUPLICATE_MEETING_PARTICIPANT':
      'Danh sách người tham gia không hợp lệ hoặc bị trùng.',
  'MEETING_PARTICIPANT_ACCOUNT_NOT_VERIFIED': 'Không xác minh được người đại diện được mời.',
  'INVALID_MEETING_SCHEDULE':
      'Thời gian lịch hẹn không hợp lệ (kết thúc phải sau bắt đầu và ở tương lai).',
  'INVALID_OFFLINE_MEETING_LOCATION': 'Lịch hẹn trực tiếp cần có địa điểm.',
  'INVALID_MEETING_URL': 'Đường dẫn họp trực tuyến không hợp lệ.',
  'MEETING_VERSION_CONFLICT': 'Lịch hẹn vừa thay đổi. Dữ liệu mới nhất đã được tải lại.',
  'MEETING_COMPLETION_NOT_ALLOWED': 'Chỉ đánh dấu hoàn thành lịch hẹn đã xác nhận và đã đến giờ.',
  'MEETING_RESPONSE_CONFLICT': 'Bạn đã phản hồi lịch hẹn này.',
  'MEETING_OWN_RESPONSE_REQUIRED': 'Bạn không nằm trong danh sách được mời của lịch hẹn này.',
  'MEETING_TERMINAL': 'Lịch hẹn đã kết thúc hoặc bị hủy.',
  'OUTCOME_DISPUTE_COMMENT_REQUIRED': 'Vui lòng ghi rõ lý do khi không đồng ý với kết quả.',
  'OUTCOME_CONNECTION_STATE_NOT_ALLOWED': 'Kết nối hiện không cho phép ghi nhận kết quả.',
  'OUTCOME_CONFIRMATION_CONFLICT': 'Doanh nghiệp đã phản hồi kết quả này.',
  'DUPLICATE_SAVED_POST': 'Mục này đã có trong danh sách đã lưu.',
  'BUSINESS_CARD_NOT_FOUND': 'Mã danh thiếp không hợp lệ, đã bị thu hồi hoặc đã hết hạn.',
  'INVALID_BUSINESS_CARD_EXPIRY': 'Thời hạn danh thiếp phải ở tương lai.',
  'EVENT_CONTEXT_PROOF_REQUIRED':
      'Không xác minh được bối cảnh sự kiện chung của hai doanh nghiệp.',
  'AI_MATCHING_NOT_CONFIGURED': 'Gợi ý đối tác bằng AI chưa được cấu hình trên hệ thống.',
  'AI_MATCHING_UNAVAILABLE': 'Không kết nối được dịch vụ AI. Vui lòng thử lại sau.',
  'AI_MATCHING_TIMEOUT': 'Dịch vụ AI phản hồi quá lâu. Vui lòng thử lại.',
  'AI_MATCHING_INVALID_RESPONSE': 'Dịch vụ AI trả về kết quả không hợp lệ. Vui lòng thử lại.',
  'PRIVATE_NEED_AI_MATCHING_DENIED': 'Bài đăng riêng tư không dùng được gợi ý đối tác.',
  'MATCHING_NEED_NOT_EFFECTIVE': 'Chỉ gợi ý cho bài đăng đang hiển thị và còn hiệu lực.',
  'MATCHING_NEED_TENANT_SCOPE_REQUIRED':
      'Bài đăng chưa được hiển thị trong hiệp hội này hoặc doanh nghiệp không còn là hội viên.',
};

String networkingMessage(AppFailure failure, [CommunityCopy copy = const CommunityCopy()]) =>
    _codeMessages[failure.code] ?? communityMessage(failure, copy);

/// Message for a code stored by the Backend (e.g. the last failed recommendation refresh).
String networkingCodeMessage(String code) =>
    _codeMessages[code] ?? 'Chưa cập nhật được gợi ý. Hệ thống sẽ tự thử lại.';

bool isVersionConflict(AppFailure failure) => failure.code?.endsWith('_VERSION_CONFLICT') ?? false;

const networkingCopy = CommunityCopy(
  forbidden: 'Doanh nghiệp không có quyền với mục giao thương này.',
  notFound: 'Không tìm thấy mục này hoặc mục không hiển thị với doanh nghiệp.',
);

const needTypeLabels = {'BUY': 'Muốn mua', 'SELL': 'Muốn bán'};

const connectionStatusLabels = {
  'PENDING': 'Chờ chấp nhận',
  'CONNECTED': 'Đã kết nối',
  'DECLINED': 'Đã từ chối',
  'BLOCKED': 'Đã chặn',
  'CLOSED': 'Đã đóng',
};

const meetingStatusLabels = {
  'PROPOSED': 'Đề xuất',
  'CONFIRMED': 'Đã xác nhận',
  'COMPLETED': 'Đã diễn ra',
  'CANCELLED': 'Đã hủy',
  'NO_SHOW': 'Vắng mặt',
};

const participantResponseLabels = {
  'PENDING': 'Chờ phản hồi',
  'ACCEPTED': 'Đồng ý',
  'DECLINED': 'Từ chối',
};

const outcomeTypeLabels = {
  'FOLLOW_UP': 'Tiếp tục trao đổi',
  'POTENTIAL_PARTNER': 'Đối tác tiềm năng',
  'INTRODUCED': 'Đã giới thiệu thêm',
  'NOT_SUITABLE': 'Chưa phù hợp',
  'OTHER': 'Khác',
};

const outcomeResponseLabels = {
  'CONFIRMED': 'Xác nhận',
  'ACKNOWLEDGED': 'Ghi nhận',
  'DISPUTED': 'Không đồng ý',
};
