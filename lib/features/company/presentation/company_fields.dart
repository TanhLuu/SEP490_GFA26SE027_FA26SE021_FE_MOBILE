import '../../../core/widgets/record_form.dart';

const visibilityChoices = {
  'PUBLIC': 'Công khai',
  'ASSOCIATION_MEMBERS': 'Hội viên hiệp hội',
  'CONNECTED_ONLY': 'Đã kết nối',
  'PRIVATE': 'Riêng tư',
};
const profileFields = [
  RecordField('displayName', 'Tên hiển thị', required: true, maxLength: 255),
  RecordField('foundedDate', 'Ngày thành lập (YYYY-MM-DD)', kind: FieldKind.date),
  RecordField('websiteUrl', 'Website', maxLength: 500, kind: FieldKind.url),
  RecordField('description', 'Giới thiệu', maxLength: 4000, kind: FieldKind.multiline),
  RecordField('logoObjectKey', 'Tham chiếu logo đã lưu', maxLength: 500),
  RecordField('companySize', 'Quy mô doanh nghiệp', maxLength: 100),
];

const companySections = {
  'contacts': (
    'Liên hệ',
    'companyContactId',
    [
      RecordField(
        'contactType',
        'Loại liên hệ',
        required: true,
        options: {
          'EMAIL': 'Email',
          'PHONE': 'Điện thoại',
          'ADDRESS': 'Địa chỉ',
          'WEBSITE': 'Website',
          'OTHER': 'Khác',
        },
      ),
      RecordField('label', 'Nhãn', maxLength: 100),
      RecordField('value', 'Thông tin liên hệ', required: true, maxLength: 500),
      RecordField('isPrimary', 'Liên hệ chính', kind: FieldKind.toggle),
      RecordField('visibilityLevel', 'Hiển thị', options: visibilityChoices),
    ],
  ),
  'representatives': (
    'Người đại diện',
    'representativeId',
    [
      RecordField(
        'accountId',
        'Mã tài khoản tham chiếu',
        required: true,
        kind: FieldKind.reference,
      ),
      RecordField('fullNameSnapshot', 'Họ tên', required: true, maxLength: 150),
      RecordField('positionTitle', 'Chức danh', maxLength: 150),
      RecordField('isPrimary', 'Đại diện chính', kind: FieldKind.toggle),
      RecordField(
        'status',
        'Trạng thái',
        required: true,
        options: {'ACTIVE': 'Hoạt động', 'INACTIVE': 'Không hoạt động'},
      ),
    ],
  ),
  'products-services': (
    'Sản phẩm / dịch vụ',
    'productServiceId',
    [
      RecordField('name', 'Tên', required: true, maxLength: 200),
      RecordField('description', 'Mô tả', maxLength: 4000, kind: FieldKind.multiline),
      RecordField('categoryText', 'Phân loại', maxLength: 200),
      RecordField('visibilityLevel', 'Hiển thị', options: visibilityChoices),
    ],
  ),
  'capabilities': (
    'Năng lực',
    'capabilityId',
    [
      RecordField('name', 'Tên năng lực', required: true, maxLength: 200),
      RecordField(
        'description',
        'Mô tả',
        required: true,
        maxLength: 4000,
        kind: FieldKind.multiline,
      ),
      RecordField('visibilityLevel', 'Hiển thị', options: visibilityChoices),
    ],
  ),
  'markets': (
    'Thị trường',
    'companyMarketId',
    [
      RecordField(
        'marketType',
        'Loại thị trường',
        required: true,
        options: {
          'DOMESTIC_REGION': 'Vùng trong nước',
          'COUNTRY': 'Quốc gia',
          'EXPORT_MARKET': 'Thị trường xuất khẩu',
        },
      ),
      RecordField('marketCode', 'Mã thị trường', required: true, maxLength: 50),
      RecordField('marketName', 'Tên thị trường', required: true, maxLength: 150),
      RecordField('isPrimary', 'Thị trường chính', kind: FieldKind.toggle),
    ],
  ),
  'industries': (
    'Ngành nghề',
    'industryId',
    [RecordField('isPrimary', 'Ngành chính', kind: FieldKind.toggle)],
  ),
  'visibility-policies': (
    'Chính sách hiển thị',
    'resourceType',
    [RecordField('visibilityLevel', 'Hiển thị', required: true, options: visibilityChoices)],
  ),
};
