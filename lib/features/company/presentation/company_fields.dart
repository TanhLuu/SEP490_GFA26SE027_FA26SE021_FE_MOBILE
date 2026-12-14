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
    maxLength: 10,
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
    'Ngày thành lập',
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

/// The only value the owner changes freely; every other value goes through a verification case.
final freeProfileFields = profileFields.where((field) => field.key == 'description').toList();

/// Verified values, prefilled with the current ones; only the changed values are sent.
final changeRequestFields = [
  const RecordField(
    'legalName',
    'Tên pháp lý',
    required: true,
    maxLength: 255,
    validator: validateCompanyName,
  ),
  const RecordField(
    'taxId',
    'Mã số thuế',
    required: true,
    maxLength: 14,
    validator: validateCompanyTax,
    checkUnchanged: false,
  ),
  ...profileFields.where((field) => field.key != 'description'),
  const RecordField(
    'reason',
    'Lý do thay đổi',
    required: true,
    maxLength: 2000,
    validator: validateChangeReason,
    kind: FieldKind.multiline,
  ),
];

const verifiedFieldLabels = {
  'legalName': 'Tên pháp lý',
  'taxId': 'Mã số thuế',
  'displayName': 'Tên hiển thị',
  'email': 'Email doanh nghiệp',
  'phone': 'Số điện thoại doanh nghiệp',
  'address': 'Địa chỉ doanh nghiệp',
  'foundedDate': 'Ngày thành lập',
};
