import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../community/domain/community_messages.dart';

import '../../../payment/domain/payment_repository.dart';

import '../../domain/event_models.dart';

const eventRegistrationLabels = {
  RegistrationStatus.confirmed: 'Đã xác nhận',
  RegistrationStatus.pendingPayment: 'Chờ thanh toán',
  RegistrationStatus.waitlisted: 'Danh sách chờ',
  RegistrationStatus.cancelled: 'Đã hủy',
};

const eventMethodLabels = {'QR': 'quét QR', 'MANUAL': 'thủ công', 'OFFLINE': 'đồng bộ ngoại tuyến'};

PaymentRepository? eventPaymentRepository(BuildContext context) {
  try {
    return context.read<PaymentRepository>();
  } on ProviderNotFoundException {
    return null;
  }
}

const eventFeeCopy = CommunityCopy(
  forbidden: 'Tài khoản không có quyền thanh toán hóa đơn này.',
  notFound: 'Không tìm thấy hóa đơn phí tham dự.',
  conflict: 'Hóa đơn không còn ở trạng thái có thể thanh toán. Kéo xuống để tải lại.',
  unavailable: 'Cổng thanh toán đang gián đoạn. Vui lòng thử lại sau.',
);

const eventVenueCopy = CommunityCopy(
  validation: 'Mã QR không đúng định dạng. Hãy quét mã ban tổ chức đang chiếu.',
  forbidden:
      'Mã QR không hợp lệ hoặc đã hết hạn (mã đổi sau mỗi 30 giây), hoặc doanh nghiệp/hội viên không còn đủ điều kiện. Hãy quét lại mã đang chiếu; nếu vẫn lỗi, liên hệ hiệp hội.',
  notFound: 'Không tìm thấy đăng ký của doanh nghiệp cho sự kiện này.',
  conflict: 'Chưa đến giờ sự kiện, sự kiện đã kết thúc hoặc đăng ký chưa đủ điều kiện điểm danh.',
  unavailable: 'Không thể điểm danh lúc này vì dịch vụ đang gián đoạn. Vui lòng thử lại sau.',
);
