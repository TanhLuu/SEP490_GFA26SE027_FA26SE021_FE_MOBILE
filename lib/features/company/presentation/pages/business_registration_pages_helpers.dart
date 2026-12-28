import '../../../../core/error/app_failure.dart';
import '../../../../core/error/failure_messages.dart';

import '../../../../core/widgets/record_form.dart';

import '../company_fields.dart';
import '../company_profile_validation.dart';

const registrationFields = [
  RecordField(
    'taxId',
    'Mã số thuế',
    required: true,
    maxLength: 14,
    validator: validateCompanyTax,
    checkUnchanged: false,
  ),
  RecordField(
    'legalName',
    'Tên pháp lý',
    required: true,
    maxLength: 255,
    validator: validateCompanyName,
  ),
  ...profileFields,
];

String? registrationFailure(AppFailure failure) => switch (failure.code) {
  'REGISTRATION_ACCOUNT_CONFLICT' =>
    'Tài khoản đang có nhiều hồ sơ doanh nghiệp. Liên hệ quản trị viên để đối soát trước khi nộp hoặc duyệt.',
  'REGISTRATION_ALREADY_EXISTS' =>
    'Bạn đã có hồ sơ doanh nghiệp. Mở Hồ sơ của tôi để theo dõi hoặc bổ sung.',
  'COMPANY_TAX_ID_IN_USE' =>
    'Mã số thuế này đã có trên hệ thống. Vui lòng kiểm tra lại hoặc liên hệ hỗ trợ.',
  'COMPANY_TAX_ID_INVALID' =>
    'Mã số thuế gồm 10 chữ số, hoặc 13 chữ số dạng 0123456787-001 với chi nhánh, và phải đúng chữ số kiểm tra.',
  'ACCOUNT_ALREADY_OWNS_COMPANY' =>
    'Tài khoản đang quản lý một doanh nghiệp. Mỗi tài khoản chỉ đăng ký một doanh nghiệp; hãy dùng tài khoản khác.',
  'ACCOUNT_ADMINISTERS_ASSOCIATION' =>
    'Tài khoản đang gắn với một hiệp hội nên không thể đăng ký doanh nghiệp. Hãy dùng tài khoản khác.',
  'REGISTRATION_SUPPLEMENT_REQUIRED' =>
    'Chưa có thay đổi nào. Vui lòng sửa thông tin hoặc giấy tờ trước khi gửi.',
  'REGISTRATION_NOT_EDITABLE' || 'LEGAL_IDENTITY_LOCKED' => 'Hồ sơ $changedNotice',
  'REGISTRATION_DOCUMENT_TYPE_INVALID' =>
    'Loại tệp này không dùng được. Chỉ nhận PDF, PNG hoặc JPEG.',
  'REGISTRATION_DOCUMENT_SIZE_INVALID' => 'Tệp phải có nội dung và không quá 10 MB.',
  'DOCUMENT_TYPE_NOT_ACTIVE' =>
    'Loại giấy tờ đã ngừng sử dụng. Tải lại danh mục và chọn loại khác.',
  'DOCUMENT_TYPE_FILE_LIMIT_REACHED' =>
    'Loại giấy tờ này đã đủ 5 tệp. Xóa tệp cũ trước khi tải thêm.',
  'DOCUMENT_TYPE_CATALOG_UNAVAILABLE' =>
    'Chưa tải được danh mục loại giấy tờ. Vui lòng thử lại sau.',
  'REGISTRATION_DOCUMENT_COUNT_LIMIT' =>
    'Mỗi hồ sơ tối đa 20 tệp. Xóa tệp không còn sử dụng trước khi tải thêm.',
  'REGISTRATION_DOCUMENT_TOTAL_LIMIT' =>
    'Toàn bộ tệp trong hồ sơ phải có nội dung và không quá 50 MB.',
  'DOCUMENT_CONTENT_INVALID' => 'Tệp bị lỗi hoặc không đọc được. Chọn PDF hoặc ảnh hợp lệ.',
  'DOCUMENT_PAGE_LIMIT' => 'PDF được có từ 1 đến 200 trang.',
  'DOCUMENT_IMAGE_DIMENSIONS_INVALID' => 'Ảnh không hợp lệ hoặc vượt quá 20 triệu điểm ảnh.',
  'REGISTRATION_DOCUMENTS_REQUIRED' => 'Hãy tải đủ các giấy tờ bắt buộc còn thiếu trước khi nộp.',
  _ => null,
};
