import '../../../core/widgets/record_form.dart';
import 'company_profile_validation.dart';

const profileFields = [
  RecordField(
    'displayName',
    'Tên hiển thị',
    required: true,
    maxLength: 255,
    validator: validateCompanyName,
  ),
  RecordField(
    'email',
    'Email doanh nghiệp',
    required: true,
    validator: validateCompanyEmail,
    maxLength: 320,
    kind: FieldKind.email,
  ),
  RecordField(
    'phone',
    'Số điện thoại doanh nghiệp',
    required: true,
    validator: validateCompanyPhone,
    maxLength: 50,
    kind: FieldKind.phone,
  ),
  RecordField(
    'address',
    'Địa chỉ doanh nghiệp',
    required: true,
    validator: validateCompanyAddress,
    maxLength: 500,
  ),
  RecordField(
    'foundedDate',
    'Ngày thành lập (YYYY-MM-DD)',
    required: true,
    validator: validateCompanyDate,
    kind: FieldKind.date,
  ),
  RecordField(
    'description',
    'Giới thiệu',
    required: true,
    validator: validateCompanyDescription,
    maxLength: 4000,
    kind: FieldKind.multiline,
  ),
];
