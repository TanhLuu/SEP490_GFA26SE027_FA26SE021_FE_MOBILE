import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';

const assistantAccessCodes = {
  'MEMBERSHIP_BENEFIT_LIMIT_REACHED',
  'MEMBERSHIP_BENEFIT_NOT_INCLUDED',
  'MEMBERSHIP_NOT_ACTIVE',
  'ACTIVE_MEMBERSHIP_REQUIRED',
  'ACTIVE_COMPANY_REQUIRED',
};
// Loading a member's remaining questions does not verify the association's AI access.
const _associationAccessCodes = {
  'AI_ENTITLEMENT_DENIED',
  'AI_ENTITLEMENT_REQUIRED',
  'AI_ENTITLEMENT_EXPIRED',
  'PLATFORM_OPERATIONAL_ACCESS_DENIED',
};
const assistantConversationGoneCodes = {
  'AI_CONVERSATION_NOT_FOUND',
  'AI_CONVERSATION_INACTIVE',
  'AI_CONVERSATION_EXPIRED',
};
const assistantTerminalCodes = {
  ..._associationAccessCodes,
  ...assistantAccessCodes,
  'AI_ASSISTANT_INVALID_RESPONSE',
  'ASSISTANT_INVALID_RESPONSE',
  'AI_OUTPUT_TRUNCATED',
  'AI_QUESTION_TOO_LONG',
  'AI_ASSISTANT_VIETNAMESE_REQUIRED',
  'AI_ASSISTANT_SENSITIVE_REQUEST',
  'AI_RATE_LIMITED',
  'AI_BUSY',
  'AI_PROVIDER_TIMEOUT',
  'AI_DOCUMENT_SELECTION_REQUIRED',
  'AI_DOCUMENT_SELECTION_UNAVAILABLE',
};

String assistantFailureMessage(AppFailure error, int? maximum) => switch (error.code) {
  'AI_ENTITLEMENT_DENIED' || 'AI_ENTITLEMENT_REQUIRED' || 'AI_ENTITLEMENT_EXPIRED' =>
    'Chưa xác nhận được quyền dùng AI của hiệp hội. Hãy thử lại sau hoặc liên hệ quản trị viên hiệp hội.',
  'PLATFORM_OPERATIONAL_ACCESS_DENIED' =>
    'Hiệp hội hiện chưa đủ điều kiện hoạt động để dùng trợ lý AI.',
  'AI_ASSISTANT_VIETNAMESE_REQUIRED' =>
    'Vui lòng đặt câu hỏi bằng tiếng Việt; tiếng Anh chỉ dùng cho tên riêng và thuật ngữ.',
  'AI_ASSISTANT_SENSITIVE_REQUEST' =>
    'Trợ lý có thể hướng dẫn bảo mật. Hãy giữ riêng mật khẩu, mã xác thực, số căn cước và khóa truy cập.',
  'MEMBERSHIP_BENEFIT_LIMIT_REACHED' => 'Đã dùng hết lượt hỏi AI trong tháng của gói hội viên.',
  'MEMBERSHIP_BENEFIT_NOT_INCLUDED' => 'Gói hội viên chưa bao gồm trợ lý AI.',
  'ACTIVE_MEMBERSHIP_REQUIRED' ||
  'MEMBERSHIP_NOT_ACTIVE' => 'Tư cách hội viên tại hiệp hội này chưa hoạt động.',
  'ACTIVE_COMPANY_REQUIRED' => 'Doanh nghiệp cần đang hoạt động để dùng trợ lý AI.',
  'AI_QUESTION_TOO_LONG' =>
    maximum == null ? 'Câu hỏi quá dài. Vui lòng viết ngắn hơn.' : 'Câu hỏi tối đa $maximum ký tự.',
  'AI_DOCUMENT_SELECTION_REQUIRED' => 'Vui lòng chọn từ 1 đến 5 tài liệu.',
  'AI_DOCUMENT_SELECTION_UNAVAILABLE' => 'Tài liệu $changedNotice',
  'AI_BUSY' => 'Hệ thống AI đang bận. Vui lòng thử lại sau.',
  'AI_ASSISTANT_TIMEOUT' || 'AI_PROVIDER_TIMEOUT' =>
    'AI xử lý quá thời gian cho phép. Bạn có thể chọn ít tài liệu hơn hoặc hỏi từng ý rồi thử lại.',
  'AI_RATE_LIMITED' => 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
  'AI_OUTPUT_TRUNCATED' =>
    'AI chưa trả lời trọn vẹn. Bạn có thể hỏi từng ý hoặc yêu cầu tóm tắt ngắn hơn.',
  'AI_PROVIDER_UNAVAILABLE' => 'Không kết nối được dịch vụ AI. Vui lòng thử lại sau.',
  'AI_PROVIDER_DISABLED' ||
  'AI_MODEL_NOT_CONFIGURED' => 'Hệ thống AI chưa sẵn sàng. Vui lòng liên hệ quản trị viên.',
  'AI_CONTEXT_PERSISTENCE_UNAVAILABLE' => 'Chưa đọc được dữ liệu tài liệu. Vui lòng thử lại sau.',
  'AI_ASSISTANT_INVALID_RESPONSE' ||
  'ASSISTANT_INVALID_RESPONSE' => 'AI chưa tạo được câu trả lời phù hợp. Bạn có thể thử lại.',
  _ => switch (error.category) {
    FailureCategory.network =>
      'Kết nối bị gián đoạn, chưa xác định kết quả. Thử lại để kiểm tra câu hỏi này.',
    FailureCategory.unauthorized => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
    FailureCategory.forbidden =>
      'Yêu cầu bị từ chối. Hãy kiểm tra tài khoản và hiệp hội đang chọn.',
    FailureCategory.server => 'Không kết nối được dịch vụ AI. Vui lòng thử lại sau.',
    _ => 'Chưa thể nhận câu trả lời. Nội dung câu hỏi được giữ lại để thử lại.',
  },
};

bool assistantCanRetry(AppFailure? error) =>
    error != null &&
    !assistantAccessCodes.contains(error.code) &&
    error.code != 'AI_QUESTION_TOO_LONG' &&
    error.code != 'AI_ASSISTANT_VIETNAMESE_REQUIRED' &&
    error.code != 'AI_ASSISTANT_SENSITIVE_REQUEST' &&
    error.code != 'AI_DOCUMENT_SELECTION_UNAVAILABLE' &&
    error.code != 'AI_DOCUMENT_SELECTION_REQUIRED' &&
    error.category != FailureCategory.unauthorized &&
    error.category != FailureCategory.forbidden;

String assistantAccessFailureMessage(AppFailure error) {
  if (assistantAccessCodes.contains(error.code) || _associationAccessCodes.contains(error.code)) {
    return assistantFailureMessage(error, null);
  }
  return switch (error.code) {
    'AI_ALLOWANCE_INVALID_RESPONSE' =>
      'Thông tin hạn mức AI chưa hợp lệ. Vui lòng thử lại hoặc liên hệ quản trị viên.',
    // Membership answers with this code when it cannot reach the AI service.
    'AI_CONFIGURATION_INVALID' => 'Không kết nối được dịch vụ AI. Vui lòng thử lại sau.',
    'AI_USAGE_LIMIT_NOT_CONFIGURED' =>
      'Giới hạn sử dụng AI chưa được cấu hình hợp lệ. Vui lòng liên hệ quản trị viên.',
    'AI_SYNC_NOT_CONFIGURED' =>
      'Kết nối đến hệ thống AI chưa được cấu hình. Vui lòng liên hệ quản trị viên.',
    'PLATFORM_QUOTA_UNAVAILABLE' => 'Chưa tải được hạn mức gói của hiệp hội. Vui lòng thử lại sau.',
    _ => switch (error.category) {
      FailureCategory.unauthorized => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      FailureCategory.forbidden => 'Bạn chưa có quyền dùng trợ lý tại hiệp hội này.',
      FailureCategory.network => 'Không kết nối được để kiểm tra hạn mức AI. Vui lòng thử lại.',
      FailureCategory.rateLimited => 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
      FailureCategory.notFound => 'Không tìm thấy thông tin để kiểm tra quyền dùng AI.',
      FailureCategory.server => 'Chưa tải được hạn mức AI từ hệ thống. Vui lòng thử lại sau.',
      _ => 'Chưa đọc được thông tin hạn mức AI. Vui lòng kiểm tra lại.',
    },
  };
}
