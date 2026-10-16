import '../../../core/widgets/record_form.dart';

const profileFields = [
  RecordField('displayName', 'Tên hiển thị', required: true, maxLength: 255),
  RecordField('email', 'Email doanh nghiệp', maxLength: 320),
  RecordField('phone', 'Số điện thoại doanh nghiệp', maxLength: 50),
  RecordField('address', 'Địa chỉ doanh nghiệp', maxLength: 500),
  RecordField('foundedDate', 'Ngày thành lập (YYYY-MM-DD)', kind: FieldKind.date),
  RecordField('description', 'Giới thiệu', maxLength: 4000, kind: FieldKind.multiline),
  RecordField('logoObjectKey', 'Tham chiếu logo đã lưu', maxLength: 500),
];
