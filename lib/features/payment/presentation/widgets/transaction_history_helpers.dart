import '../../../../core/utils/date_format.dart';

const transactionHistoryStatuses = {
  '': 'Tất cả trạng thái',
  'PAID': 'Đã thanh toán',
  'ISSUED': 'Chờ thanh toán',
  'VOID': 'Đã hủy',
};

const transactionHistoryTypes = {
  '': 'Tất cả giao dịch',
  'MEMBERSHIP_FEE': 'Phí hội viên',
  'EVENT_FEE': 'Phí sự kiện',
};

String transactionHistoryWhen(String? value) =>
    formatDateTime(DateTime.tryParse(value ?? '')) ?? '';
