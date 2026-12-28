import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';

String workflowFailure(AppFailure failure) => switch (failure.code) {
  'PAYMENT_SOURCE_CHANGED' => 'Yêu cầu thanh toán $changedNotice',
  'PAYMENT_LINK_INVALID' => 'Chưa có đường dẫn PayOS hợp lệ. Thử lại cùng khoản thanh toán.',
  'MEMBERSHIP_BENEFIT_LIMIT_REACHED' => 'Đã dùng hết hạn mức của gói hội viên.',
  'MEMBERSHIP_BENEFIT_NOT_INCLUDED' => 'Gói hội viên chưa bao gồm chức năng này.',
  'MEMBERSHIP_NOT_ACTIVE' =>
    'Cần gói hội viên đã thanh toán và còn hiệu lực. Vui lòng đăng ký hoặc gia hạn.',
  'MEMBERSHIP_BENEFIT_UNAVAILABLE' => 'Chưa xác minh được hạn mức. Vui lòng thử lại sau.',
  'MEMBERSHIP_BENEFIT_TENANT_REQUIRED' => 'Vui lòng chọn hiệp hội để kiểm tra quyền lợi của gói.',
  'BUSINESS_REGISTRATION_NOT_APPROVED' =>
    'Doanh nghiệp cần được BizConnect duyệt hồ sơ trước khi gia nhập hiệp hội.',
  'PACKAGE_CYCLE_IMMUTABLE' =>
    'Chu kỳ của gói đã được cố định. Hãy tạo gói mới nếu cần chu kỳ khác.',
  'PACKAGE_OFFER_NOT_AVAILABLE' =>
    'Gói đã ngừng bán hoặc có phiên bản mới. Tải lại danh sách trước khi chọn.',
  'PENDING_PACKAGE_PURCHASE_EXISTS' =>
    'Đã có yêu cầu mua gói chờ thanh toán. Hoàn tất yêu cầu đó trước.',
  'SCHEDULED_PACKAGE_PURCHASE_EXISTS' =>
    'Đã có kỳ trả trước. Kỳ này tự bắt đầu khi kỳ hiện tại kết thúc; bạn có thể mua thêm sau đó.',
  'RENEWAL_PREVIEW_CHANGED' => 'Gói hoặc kỳ đăng ký $changedNotice',
  'PACKAGE_RENEWAL_UNAVAILABLE' => 'Gói hiện tại đã ngừng bán. Chọn đổi gói khác.',
  'PACKAGE_CHANGE_NOT_ALLOWED' =>
    'Chỉ đổi ngay khi có kỳ hội viên đang hoạt động. Tải lại trạng thái.',
  'USE_RENEWAL_OR_CHANGE_PLAN' => 'Chọn Gia hạn hoặc Đổi gói ngay cho kỳ đang sử dụng.',
  'EXISTING_MEMBERSHIP_INVOICE_REQUIRES_PAYMENT' =>
    'Hội viên còn hóa đơn cũ chưa thanh toán. Hoàn tất hóa đơn hiện có trước.',
  'INVALID_PACKAGE_PRICE' => 'Giá gói phải là số nguyên từ 1.000 đến 50.000.000 đồng.',
  'PACKAGE_PAYMENT_AMOUNT_UNSUPPORTED' =>
    'Giá sau khuyến mãi phải là số nguyên từ 1.000 đến 50.000.000 đồng.',
  'INVALID_PACKAGE_CYCLE' => 'Chọn chu kỳ theo tháng hoặc theo năm.',
  'PAID_MEMBERSHIP_TERM_REQUIRED' =>
    'Kỳ đã thanh toán đã hết hạn. Hãy mua gói để hoạt động trở lại.',

  'MEMBERSHIP_PAYMENT_IN_PROGRESS' =>
    'Còn khoản mua gói đang chờ thanh toán. Hoàn tất thanh toán hoặc hủy khoản đó rồi thử lại.',
  'PACKAGE_PAYMENT_ALREADY_COLLECTED' =>
    'Khoản thanh toán đã được ghi nhận nên không thể hủy. Tải lại để xem gói được kích hoạt.',
  'PACKAGE_PAYMENT_CANCELLATION_PENDING' =>
    'Cổng thanh toán chưa xác nhận hủy giao dịch. Vui lòng thử lại sau ít phút.',
  'PACKAGE_PRICE_OUT_OF_RANGE' => 'Giá gói phải là số nguyên từ 1.000 đến 50.000.000 đồng.',
  'PROMOTION_PRICE_OUT_OF_RANGE' =>
    'Giá sau khuyến mãi phải là số nguyên từ 1.000 đến 50.000.000 đồng.',
  'CANCELLATION_REASON_REQUIRED' => 'Chưa ghi nhận được yêu cầu hủy. Tải lại rồi thử lại.',
  'PACKAGE_PURCHASE_NOT_PENDING' => 'Yêu cầu mua gói $changedNotice',
  'INVALID_RETURN_PATH' => 'Trang quay lại sau thanh toán không hợp lệ.',
  'INVALID_MEMBERSHIP_TRANSITION' => 'Trạng thái hội viên $changedNotice',
  'CONCURRENCY_CONFLICT' => 'Dữ liệu $changedNotice',
  'MEMBERSHIP_APPLICATION_ALREADY_EXISTS' =>
    'Đã có yêu cầu gia nhập. Mở Yêu cầu đã gửi để theo dõi.',
  'MEMBERSHIP_ALREADY_EXISTS' => 'Doanh nghiệp đã tham gia hiệp hội. Xem gói hiện tại để tiếp tục.',
  'INVITATION_EXPIRED' => 'Lời mời đã hết hạn. Doanh nghiệp có thể gửi yêu cầu gia nhập mới.',
  'TENANT_PAYMENT_CONFIGURATION_NOT_AVAILABLE' =>
    'Hiệp hội chưa có cấu hình nhận thanh toán khả dụng.',
  'PAYOUT_BANK_ACCOUNT_CHANGED' =>
    'Tài khoản nhận tiền của hiệp hội vừa thay đổi và chưa được BizConnect duyệt. Vui lòng liên hệ hiệp hội.',
  'COMPANY_NOT_ACTIVE' =>
    'Doanh nghiệp đang bị tạm đình chỉ hoặc chưa được duyệt nên chưa làm được việc này.',
  'INVOICE_NOT_PAYABLE' => 'Khoản phí hiện không đủ điều kiện thanh toán.',
  'TENANT_NOT_ACTIVE' => 'Hiệp hội đang tạm ngưng nên chưa mua hoặc gia hạn được gói.',
  'TENANT_ON_HOLD' => 'Hiệp hội đang tạm đình chỉ, chưa thể tạo thanh toán mới.',
  'PAYMENT_ACTIVITY_UNAVAILABLE' =>
    'Chưa kiểm tra được trạng thái hoạt động. Vui lòng thử lại sau.',
  'PAYER_ON_HOLD' =>
    'Doanh nghiệp đang bị quản trị nền tảng đình chỉ nên chưa thể bắt đầu thanh toán mới.',
  _ => failureMessage(failure),
};
