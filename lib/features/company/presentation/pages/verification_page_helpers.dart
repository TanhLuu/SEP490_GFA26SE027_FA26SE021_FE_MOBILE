import '../../../../core/utils/date_format.dart';
import '../../domain/company_profile_change.dart';
import '../../domain/verification_case_view.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/error/failure_messages.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../company_fields.dart';

/// Shown when an open reverification is what suspended the company: the way out is this request, not support.
const suspendedByRequestMessage =
    'Doanh nghiệp đang bị đình chỉ vì yêu cầu này. Nộp đủ giấy tờ và được duyệt thì doanh nghiệp tự hoạt động lại.';

const verificationKindLabels = {
  'CHANGE_REQUEST': 'Yêu cầu thay đổi thông tin',
  'REVERIFICATION': 'Yêu cầu xác minh lại',
};

/// Optional documents the owner added on their own share the reverification flow but are not a platform request.
String verificationTitle(VerificationCaseView view) =>
    view.selfSubmitted ? 'Tự bổ sung giấy tờ' : (verificationKindLabels[view.record.kind] ?? '');

/// What the open case does with a document type.
const documentProgressLabels = {
  'REQUESTED': 'Nền tảng đang yêu cầu',
  'DRAFT': 'Đang soạn, chưa gửi',
  'NEEDS_MORE': 'Cần bổ sung',
  'IN_REVIEW': 'Chờ duyệt',
};

/// Why the owner cannot add optional documents on their own now.
const selfSubmissionBlocks = {
  'COMPANY_NOT_VERIFIED': 'Doanh nghiệp cần được xác minh trước khi tự bổ sung giấy tờ.',
  'COMPANY_NOT_ACTIVE': 'Doanh nghiệp không đang hoạt động nên chưa thể tự bổ sung giấy tờ.',
  'MANDATORY_DOCUMENTS_MISSING':
      'Doanh nghiệp đang thiếu giấy tờ bắt buộc. Hãy nộp giấy tờ bắt buộc trước, sau đó mới tự bổ sung giấy tờ không bắt buộc.',
  'VERIFICATION_CASE_ALREADY_OPEN':
      'Đang có một hồ sơ chưa xử lý xong. Khi hồ sơ đó có kết quả, bạn có thể bổ sung tiếp.',
  'VERIFICATION_REQUEST_EXPIRED':
      'Hồ sơ tự bổ sung đã quá 14 ngày và đang được đóng. Hãy tải lại sau ít phút để bắt đầu lại.',
  'SELF_SUBMISSION_OWNER_UNKNOWN':
      'Chỉ tài khoản đã đăng ký doanh nghiệp mới tự bổ sung được giấy tờ.',
};

const verificationStatusLabels = {
  'AWAITING_OWNER': 'Chờ doanh nghiệp bổ sung',
  'SUBMITTED': 'Đang chờ nền tảng duyệt',
  'UNDER_REVIEW': 'Đang xem xét',
  'APPROVED': 'Đã duyệt',
  'REJECTED': 'Không được duyệt',
  'CANCELLED': 'Đã hủy',
};

const verificationStatusTones = {
  'AWAITING_OWNER': StatusTone.warning,
  'SUBMITTED': StatusTone.info,
  'UNDER_REVIEW': StatusTone.info,
  'APPROVED': StatusTone.success,
  'REJECTED': StatusTone.danger,
  'CANCELLED': StatusTone.neutral,
};

const verificationProposalKeys = {
  'legalName': 'proposedLegalName',
  'taxId': 'proposedTaxId',
  'displayName': 'proposedDisplayName',
  'email': 'proposedEmail',
  'phone': 'proposedPhone',
  'address': 'proposedAddress',
  'foundedDate': 'proposedFoundedDate',
};

const verificationHistoryLabels = {
  ...verifiedFieldLabels,
  'LEGAL_NAME': 'Tên pháp lý',
  'TAX_ID': 'Mã số thuế',
  'DISPLAY_NAME': 'Tên hiển thị',
  'EMAIL': 'Email doanh nghiệp',
  'PHONE': 'Số điện thoại doanh nghiệp',
  'ADDRESS': 'Địa chỉ doanh nghiệp',
  'FOUNDED_DATE': 'Ngày thành lập',
  'DESCRIPTION': 'Giới thiệu',
  'LOGO': 'Logo',
  'INDUSTRY': 'Ngành nghề',
  'PUBLIC_SETTINGS': 'Thông tin công khai',
  'REPRESENTATIVE': 'Người đại diện',
  'INDUSTRIES': 'Ngành nghề',
};

/// What a history entry says: the logo reads as added, replaced or removed (its stored file names
/// mean nothing to people), the description as updated, anything else as old → new.
String verificationHistoryDetail(CompanyProfileChange change) {
  final field = change.field;
  if (field == 'DESCRIPTION') return 'Nội dung giới thiệu đã được cập nhật';
  if (field == 'PUBLIC_SETTINGS') {
    // Only what changed: fields made public and fields hidden.
    Set<String> fields(String key) => {
      for (final item in change.valueFor(key).split(','))
        if (item.trim().isNotEmpty) verificationHistoryLabels[item.trim()] ?? item.trim(),
    };
    final before = fields('oldValue'), after = fields('newValue');
    final shown = after.difference(before), hidden = before.difference(after);
    return [
      if (shown.isNotEmpty) 'Công khai thêm: ${shown.join(', ')}',
      if (hidden.isNotEmpty) 'Ẩn: ${hidden.join(', ')}',
      if (shown.isEmpty && hidden.isEmpty) 'Cập nhật cài đặt hiển thị',
    ].join(' · ');
  }
  if (field == 'LOGO') {
    final before = change.oldValue.isNotEmpty;
    final after = change.newValue.isNotEmpty;
    return !before ? 'Đã thêm logo' : (after ? 'Đã thay logo' : 'Đã xóa logo');
  }
  // A value that appears or disappears reads as added/removed instead of "— → value".
  if (change.oldValue.trim().isEmpty) {
    return 'Thêm: ${verificationHistoryValue(change, 'newValue')}';
  }
  if (change.newValue.trim().isEmpty) {
    return 'Bỏ: ${verificationHistoryValue(change, 'oldValue')}';
  }
  return '${verificationHistoryValue(change, 'oldValue')} → ${verificationHistoryValue(change, 'newValue')}';
}

/// Badge of a request; one the platform closed at its deadline says so.
String verificationStatusLabel(VerificationCaseView view) => view.closedByDeadline
    ? 'Đã tự đóng'
    : (verificationStatusLabels[view.record.status] ?? view.record.status);

/// The one date that matters now for a request for documents, in words; null when there is none. A submitted request
/// never shows its deadline: waiting for the review cannot make the documents late.
String? verificationDeadline(VerificationCaseView view) {
  final item = view.record;
  String? day(String? value) {
    final at = DateTime.tryParse(value ?? '');
    return at == null ? null : verificationDay(at);
  }

  switch (item.status) {
    case 'AWAITING_OWNER':
      final due = DateTime.tryParse(item.dueAt ?? '');
      if (due == null) return null;
      if (view.overdue) {
        return item.enforced ? 'Đã quá hạn – Tạm đình chỉ' : 'Đã tự đóng – Không bị đình chỉ';
      }
      return '${item.submittedAt == null ? 'Hạn nộp' : 'Hạn bổ sung'}: ${verificationDay(due)} ${formatClock(due)}';
    case 'SUBMITTED':
      final at = day(item.submittedAt);
      return at == null ? null : 'Đã nộp: $at – Đang chờ xét duyệt';
    case 'APPROVED':
      final at = day(item.decidedAt);
      return at == null ? null : 'Đã duyệt: $at';
    case 'REJECTED':
      final at = day(item.decidedAt);
      return at == null ? null : 'Bị từ chối: $at';
    case 'CANCELLED':
      if (view.closedByDeadline) return 'Đã tự đóng – Không bị đình chỉ';
      final at = day(item.decidedAt);
      return at == null ? null : 'Đã đóng: $at';
    default:
      return null;
  }
}

/// Title of a history line; one that keeps the status is the platform's own update, e.g. a new deadline.
String verificationStepLabel(String fromStatus, String toStatus) =>
    fromStatus == toStatus && toStatus.isNotEmpty
    ? 'Hệ thống cập nhật yêu cầu'
    : (verificationStatusLabels[toStatus] ?? '');

/// Day heading of the change log, in Vietnam time.
String verificationDay(DateTime instant) {
  final at = vietnamWallTime(instant);
  return '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')}/${at.year}';
}

String verificationHistoryValue(CompanyProfileChange change, String key) {
  final value = change.valueFor(key);
  if (value.isEmpty) return '—';
  if (change.field == 'PUBLIC_SETTINGS') {
    return value
        .split(',')
        .map((field) => verificationHistoryLabels[field.trim()] ?? field.trim())
        .join(', ');
  }
  if (change.field == 'FOUNDED_DATE') {
    final date = DateTime.tryParse(value);
    if (date != null) {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }
  return value;
}

const nothingChangedMessage =
    'Chưa có thay đổi nào. Vui lòng sửa ít nhất một thông tin trước khi gửi.';

const verificationFailures = {
  'VERIFICATION_CASE_ALREADY_OPEN': 'Doanh nghiệp đang có một hồ sơ cùng loại chưa xử lý xong.',
  'VERIFICATION_CASE_NOT_EDITABLE': 'Hồ sơ đã được nộp hoặc đã đóng, không thể chỉnh sửa.',
  'INVALID_VERIFICATION_TRANSITION': 'Hồ sơ $changedNotice',
  'CHANGE_REQUEST_EMPTY': nothingChangedMessage,
  'LEGAL_CHANGE_DOCUMENT_REQUIRED':
      'Thay đổi tên pháp lý, mã số thuế hoặc ngày thành lập cần kèm giấy tờ chứng minh.',
  'REQUESTED_DOCUMENTS_MISSING':
      'Hãy tải đủ giấy tờ bắt buộc. Với yêu cầu giấy tờ không bắt buộc, cần ít nhất 1 tệp.',
  'VERIFICATION_REQUEST_EXPIRED':
      'Hồ sơ giấy tờ không bắt buộc đã quá hạn nên không nhận nữa. Doanh nghiệp không bị tạm đình chỉ.',
  'MANDATORY_DOCUMENTS_MISSING':
      'Doanh nghiệp đang thiếu giấy tờ bắt buộc. Hãy nộp giấy tờ bắt buộc trước.',
  'COMPANY_NOT_VERIFIED': 'Doanh nghiệp cần được xác minh trước khi tự bổ sung giấy tờ.',
  'SELF_SUBMISSION_OWNER_UNKNOWN':
      'Chỉ tài khoản đã đăng ký doanh nghiệp mới tự bổ sung được giấy tờ.',
  'DOCUMENT_TYPE_MANDATORY':
      'Giấy tờ này vừa chuyển thành bắt buộc; nền tảng sẽ gửi yêu cầu nộp. Hãy tải lại.',
  'VERIFICATION_DOCUMENT_TYPES_LIMIT': 'Mỗi hồ sơ tối đa 10 loại giấy tờ. Hãy nộp hồ sơ này trước.',
  'VERIFICATION_SUPPLEMENT_REQUIRED':
      'Chưa có thay đổi nào. Vui lòng sửa thông tin hoặc giấy tờ trước khi gửi.',
  'DOCUMENT_TYPE_FILE_LIMIT_REACHED':
      'Loại giấy tờ này đã đủ 5 tệp trong hồ sơ. Xóa bớt một tệp trước khi tải thêm.',
  'DOCUMENT_TYPE_NOT_REQUESTED': 'Chỉ nộp các loại giấy tờ được yêu cầu.',
  'DOCUMENT_LIMIT_REACHED':
      'Hồ sơ tối đa 20 tệp. Xóa bớt tệp cũ (nền tảng vẫn xem được lần nộp trước) trước khi tải thêm.',
  'COMPANY_TAX_ID_IN_USE':
      'Mã số thuế này đã có trên hệ thống. Vui lòng kiểm tra lại hoặc liên hệ hỗ trợ.',
  'COMPANY_TAX_ID_INVALID':
      'Mã số thuế gồm 10 chữ số, hoặc 13 chữ số dạng 0123456787-001 với chi nhánh, và phải đúng chữ số kiểm tra.',
  'COMPANY_NOT_ACTIVE': 'Doanh nghiệp đang bị đình chỉ nên chưa thực hiện được thao tác này.',
  'CONCURRENCY_CONFLICT': 'Hồ sơ $changedNotice',
  'REGISTRATION_DOCUMENT_TYPE_INVALID':
      'Loại tệp này không dùng được. Chỉ nhận PDF, PNG hoặc JPEG.',
  'REGISTRATION_DOCUMENT_SIZE_INVALID': 'Tệp phải có nội dung và không quá 10 MB.',
};

String verificationFailure(AppFailure failure) =>
    verificationFailures[failure.code] ?? 'Chưa thực hiện được thao tác. Vui lòng thử lại.';

String verificationDate(Object? value) =>
    formatDateTime(DateTime.tryParse(value?.toString() ?? '')) ?? '—';
