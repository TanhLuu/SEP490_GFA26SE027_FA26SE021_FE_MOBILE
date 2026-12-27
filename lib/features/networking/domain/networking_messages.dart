import '../../../core/error/app_failure.dart';
import '../../community/domain/community_messages.dart';

/// B2B ProblemDetails carry a stable `code`; the known ones get specific copy and everything else
/// falls back to the HTTP status. 401 is handled by the API client (one refresh, then sign-out).
const _codeMessages = {
  'PRODUCT_CATEGORY_REQUIRED': 'Chọn danh mục để lưu hoặc kích hoạt tin.',
  'PRODUCT_CATEGORY_NOT_LEAF': 'Chọn một danh mục con trong nhóm sản phẩm.',
  'PRODUCT_CATEGORY_INACTIVE': 'Danh mục hoặc nhóm đã tắt. Chọn danh mục đang bật.',
  'PRODUCT_CATEGORY_NOT_FOUND': 'Danh mục không còn tồn tại. Tải lại và chọn danh mục khác.',
  'PRODUCT_CATEGORY_INVALID': 'Thông tin danh mục sản phẩm không hợp lệ.',
  'INVALID_NEED_TRADE_DETAILS': 'Thông tin giao thương không hợp lệ.',
  'INVALID_NEED_EXPIRY': 'Chọn ngày và giờ kết thúc trong tương lai.',
  'NEED_DISPLAY_EXTENSION_NOT_NEEDED':
      'Bài đang có thời hạn dài hơn kỳ mặc định. Bạn có thể chọn ngày kết thúc khác.',
  'ELIGIBLE_SCOPE_MEMBERSHIP_REQUIRED':
      'Vui lòng kiểm tra lại tư cách hội viên tại các hiệp hội đã chọn.',
  'NEED_DISPLAY_ENDED': 'Bài đã kết thúc hiển thị. Bạn có thể đăng lại thành bản nháp mới.',
  'POST_POLICY_NOT_CONFIGURED': 'Chưa có cấu hình thời hạn bài đăng. Vui lòng liên hệ hỗ trợ.',
  'INVALID_NEED_PRICE': 'Giá hoặc cách tính giá không hợp lệ.',
  'INVALID_NEED_QUANTITY': 'Số lượng hoặc đơn vị tính không hợp lệ.',
  'INVALID_NEED_SPECIFICATION': 'Quy cách sản phẩm tối đa 300 ký tự.',
  'INVALID_NEED_MIN_ORDER':
      'Đơn tối thiểu chỉ dùng cho bài muốn bán, phải lớn hơn 0 và không vượt số lượng có thể cung cấp.',
  'INVALID_NEED_PACKAGING':
      'Quy cách đóng gói cần cả số lượng và đơn vị bên trong, khác đơn vị của bài.',
  'NEED_PACKAGING_NOT_ALLOWED_FOR_STANDARD_UNIT':
      'Đơn vị này đã có quy đổi chuẩn (ví dụ tấn, kg) nên không cần khai quy cách đóng gói.',
  'NEED_DELIVERY_WINDOW_ELAPSED':
      'Thời hạn giao hàng đã qua. Cập nhật thời gian trước khi công bố bài.',
  'INVALID_NEED_DELIVERY_WINDOW': 'Khoảng thời gian giao/triển khai không hợp lệ.',
  'MEASUREMENT_UNIT_INACTIVE': 'Đơn vị tính đã ngừng sử dụng. Vui lòng chọn đơn vị khác.',
  'MEASUREMENT_UNIT_NOT_FOUND': 'Không tìm thấy đơn vị tính đã chọn.',

  'MESSAGE_ATTACHMENT_TYPE_NOT_ALLOWED': 'Chỉ gửi ảnh PNG/JPEG/WebP, Word (.doc/.docx) hoặc PDF.',
  'MESSAGE_ATTACHMENT_CONTENT_INVALID':
      'Nội dung tệp không khớp định dạng hoặc tệp bị hỏng. Vui lòng chọn lại.',
  'MESSAGE_ATTACHMENT_TOO_LARGE': 'Mỗi tệp tối đa 10 MB.',
  'INVALID_MESSAGE_ATTACHMENTS': 'Mỗi tin nhắn đính kèm từ 1 đến 5 tệp.',
  'MESSAGE_ATTACHMENT_STORAGE_UNAVAILABLE': 'Chưa thể truy cập tệp. Vui lòng thử lại sau.',
  'ATTACHMENT_NOT_FOUND': 'Tệp không còn tồn tại hoặc bạn không có quyền xem.',

  'ACTIVE_COMPANY_REQUIRED':
      'Doanh nghiệp của bạn đang bị tạm đình chỉ hoặc chưa được duyệt nên chưa dùng được Thị trường.',
  'ACTIVE_MEMBERSHIP_REQUIRED':
      'Tư cách hội viên của bạn ở hiệp hội này chưa hoạt động (chưa mua gói, hết hạn hoặc đang tạm ngưng). '
      'Mở Hiệp hội để xem lý do.',
  'ACTIVE_COMPANIES_REQUIRED': 'Cả hai doanh nghiệp phải đang hoạt động để kết nối.',
  'CONNECTION_RETRY_COOLDOWN':
      'Chưa thể kết nối trong thời gian chờ 15 phút. Vui lòng thử lại sau.',
  'CONNECTION_BLOCKER_REQUIRED': 'Chỉ doanh nghiệp đã chặn mới được bỏ chặn.',
  'CONNECTION_REQUESTER_REQUIRED': 'Chỉ bên gửi được rút lời mời đang chờ.',
  'MEETING_TIME_UNCHANGED': 'Hãy chọn thời gian khác lịch hiện tại.',
  'MEETING_ALREADY_STARTED': 'Lịch đã bắt đầu, không thể đổi giờ hoặc hủy.',
  'MEETING_TENANT_CONTEXT_REQUIRED': 'Chọn hiệp hội phù hợp với kết nối này.',
  'MEETING_REQUEST_CONFLICT':
      'Yêu cầu này đã được dùng cho một lịch khác. Hãy kiểm tra danh sách lịch hẹn.',
  'MEETING_RESPONSE_WINDOW_ENDED': 'Lịch hẹn đã tới giờ và không còn nhận phản hồi.',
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
  'CONNECTION_SOURCE_UNAVAILABLE':
      'Không xác định được nguồn lời mời. Hãy từ chối và tạo lời mời mới.',
  'EVENT_CONNECTION_CONTEXT_VERIFICATION_DEFERRED':
      'Tạm thời chưa thể xác minh sự kiện của lời mời này.',
  'CONNECTION_STATE_CONFLICT': 'Trạng thái kết nối không cho phép thao tác này.',
  'INVALID_CONNECTION_TRANSITION': 'Trạng thái kết nối không cho phép thao tác này.',
  'CONNECTION_RECIPIENT_REQUIRED':
      'Chỉ doanh nghiệp nhận lời mời mới có thể chấp nhận hoặc từ chối.',
  'CONNECTION_UNAVAILABLE': 'Hiện không thể tiếp tục trao đổi với doanh nghiệp này.',
  'CONNECTION_REOPEN_POLICY_REQUIRED': 'Chưa thể kết nối lúc này.',
  'MESSAGING_RELATIONSHIP_NOT_ACTIVE': 'Hiện không thể gửi tin nhắn cho doanh nghiệp này.',
  'MEETING_CONNECTED_CONNECTION_REQUIRED': 'Chỉ đặt lịch hẹn khi hai doanh nghiệp đang kết nối.',
  'MEETING_COUNTERPART_REPRESENTATIVE_REQUIRED':
      'Đối tác chưa có người đại diện để nhận lịch hẹn. Hãy thử lại sau.',
  'SELF_INTRODUCTION_NOT_ALLOWED':
      'Không thể tự giới thiệu doanh nghiệp của bạn. Hãy gửi lời mời kết nối trực tiếp.',
  'MEETING_PARTICIPANT_ACCOUNT_NOT_VERIFIED': 'Không xác minh được người đại diện được mời.',
  'INVALID_MEETING_SCHEDULE':
      'Thời gian lịch hẹn không hợp lệ (kết thúc phải sau bắt đầu và ở tương lai).',
  'INVALID_OFFLINE_MEETING_LOCATION': 'Lịch hẹn trực tiếp cần có địa điểm.',
  'INVALID_MEETING_URL': 'Đường dẫn họp trực tuyến không hợp lệ.',
  'MEETING_VERSION_CONFLICT': 'Lịch hẹn vừa thay đổi. Dữ liệu mới nhất đã được tải lại.',
  'MEETING_COMPLETION_NOT_ALLOWED':
      'Chỉ đánh dấu hoàn thành lịch hẹn đã xác nhận sau giờ kết thúc.',
  'MEETING_RESPONSE_CONFLICT': 'Bạn đã phản hồi lịch hẹn này.',
  'MEETING_OWN_RESPONSE_REQUIRED': 'Bạn không nằm trong danh sách được mời của lịch hẹn này.',
  'MEETING_TERMINAL': 'Lịch hẹn đã kết thúc hoặc bị hủy.',
  'DUPLICATE_SAVED_POST': 'Mục này đã có trong danh sách đã lưu.',
  'BUSINESS_CARD_PROFILE_UNAVAILABLE':
      'Chưa tải được thông tin danh thiếp từ tài khoản. Vui lòng thử lại.',
  'BUSINESS_CARD_QR_NOT_FOUND': 'QR không hợp lệ hoặc doanh nghiệp hiện không khả dụng.',
  'EVENT_CONTEXT_PROOF_REQUIRED':
      'Không xác minh được bối cảnh sự kiện chung của hai doanh nghiệp.',
  'AI_MATCHING_NOT_CONFIGURED': 'Gợi ý đối tác bằng AI chưa được cấu hình trên hệ thống.',
  'AI_MATCHING_UNAVAILABLE': 'Không kết nối được dịch vụ AI. Vui lòng thử lại sau.',
  'AI_MATCHING_INDEXING_IN_PROGRESS':
      'Đang chuẩn bị dữ liệu bài đăng để ghép đối tác. Kết quả sẽ tự cập nhật khi hoàn tất.',
  'AI_BUSY': 'Hệ thống AI đang bận, vui lòng thử lại sau.',
  'AI_RATE_LIMITED': 'Thao tác quá nhanh, vui lòng thử lại sau ít phút.',
  'AI_OUTPUT_TRUNCATED':
      'AI chưa trả lời trọn vẹn trong giới hạn hiện tại. Hãy chia câu hỏi thành từng ý hoặc yêu cầu tóm tắt ngắn hơn.',
  'AI_MATCHING_TIMEOUT': 'Dịch vụ AI phản hồi quá lâu. Vui lòng thử lại.',
  'AI_MATCHING_INVALID_RESPONSE': 'Dịch vụ AI trả về kết quả không hợp lệ. Vui lòng thử lại.',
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
  'BLOCKED': 'Bạn đã chặn',
  'UNAVAILABLE': 'Không thể trao đổi',
  'CANCELLED': 'Đã rút lời mời',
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
