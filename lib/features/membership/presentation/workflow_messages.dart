import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';

String workflowFailure(AppFailure failure) => switch (failure.code) {
  'CONCURRENCY_CONFLICT' =>
    'Dữ liệu đã được cập nhật. Tải lại, kiểm tra và thực hiện lại thao tác.',
  'FINANCIAL_RECALCULATION_CONTRACT_DEFERRED' =>
    'Đổi hạng có phí chưa khả dụng. Hệ thống chưa hỗ trợ tính lại phí hoặc phân bổ theo thời gian.',
  'REQUIRED_INFORMATION_MISSING' => 'Vui lòng trả lời đầy đủ các yêu cầu bắt buộc.',
  'REQUIRED_DOCUMENT_MISSING' => 'Vui lòng cung cấp metadata tài liệu cho các yêu cầu bắt buộc.',
  'OPEN_INFORMATION_REQUESTS' => 'Vui lòng phản hồi mọi yêu cầu bổ sung trước khi gửi lại.',
  'INVITATION_EXPIRED' => 'Lời mời đã hết hạn. Tải lại để xem trạng thái mới nhất.',
  'TENANT_PAYMENT_CONFIGURATION_NOT_AVAILABLE' =>
    'Hiệp hội chưa có cấu hình nhận thanh toán khả dụng.',
  'COMPANY_NOT_ACTIVE' => 'Doanh nghiệp chưa ở trạng thái hoạt động.',
  'INVOICE_NOT_PAYABLE' => 'Khoản phí hiện không đủ điều kiện thanh toán.',
  'PENDING_CHANGE_REQUEST_EXISTS' => 'Hội viên đã có một yêu cầu thay đổi đang chờ xử lý.',
  _ => failureMessage(failure),
};
