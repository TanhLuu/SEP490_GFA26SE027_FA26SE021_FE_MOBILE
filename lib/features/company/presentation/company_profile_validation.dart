String? _text(String? supplied, String label, int min, int max, {bool multiline = false}) {
  final value = supplied?.trim() ?? '';
  if (value.isEmpty) return 'Vui lòng nhập $label.';
  if (value.length < min || value.length > max) return 'Nhập từ $min đến $max ký tự.';
  if (value.runes.any(
    (c) => (c < 32 || (c >= 127 && c <= 159)) && !(multiline && [9, 10, 13].contains(c)),
  )) {
    return 'Thông tin chứa ký tự không hợp lệ.';
  }
  return null;
}

String? validateCompanyName(String? value) => _text(value, 'tên doanh nghiệp', 2, 255);
String? validateCompanyAddress(String? value) => _text(value, 'địa chỉ doanh nghiệp', 5, 500);
String? validateCompanyDescription(String? value) =>
    _text(value, 'giới thiệu', 10, 4000, multiline: true);
const _taxWeights = [31, 29, 23, 19, 17, 13, 7, 5, 3];
const _taxInvalid =
    'Mã số thuế gồm 10 chữ số, hoặc 13 chữ số dạng 0123456787-001 với chi nhánh, và phải đúng chữ số kiểm tra.';

/// A tax ID the authority can issue: 10 digits whose last one checks the first nine,
/// plus 001-999 for a branch (the dash is optional).
String? validateCompanyTax(String? supplied) {
  final value = (supplied ?? '').replaceAll(RegExp(r'\s'), '');
  if (value.isEmpty) return 'Vui lòng nhập mã số thuế.';
  final match = RegExp(r'^([0-9]{10})(?:-?([0-9]{3}))?$').firstMatch(value);
  if (match == null || match.group(2) == '000') return _taxInvalid;
  final digits = match.group(1)!.split('').map(int.parse).toList();
  var sum = 0;
  for (var i = 0; i < _taxWeights.length; i++) {
    sum += _taxWeights[i] * digits[i];
  }
  return 10 - sum % 11 == digits[9] ? null : _taxInvalid;
}

String? validateCompanyEmail(String? supplied) {
  final invalid = _text(supplied, 'email doanh nghiệp', 3, 320);
  if (invalid != null) return invalid;
  return RegExp(r'^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$').hasMatch(supplied!.trim())
      ? null
      : 'Email chưa hợp lệ.';
}

String? validateCompanyPhone(String? supplied) {
  final value = supplied?.trim() ?? '';
  if (value.isEmpty) return 'Vui lòng nhập số điện thoại doanh nghiệp.';
  return RegExp(r'^0[0-9]{9}$').hasMatch(value)
      ? null
      : 'Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng 0.';
}

String? validateCompanyDate(String? supplied) {
  final value = supplied?.trim() ?? '';
  if (value.isEmpty) return 'Vui lòng nhập ngày thành lập.';
  final date = DateTime.tryParse(value);
  final today = DateTime.now()
      .toUtc()
      .add(const Duration(hours: 7))
      .toIso8601String()
      .substring(0, 10);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
      date == null ||
      date.toIso8601String().substring(0, 10) != value ||
      value.compareTo('1900-01-01') < 0 ||
      value.compareTo(today) > 0) {
    return 'Chọn ngày thành lập từ 01/01/1900 đến hôm nay.';
  }
  return null;
}

String? validateChangeReason(String? value) =>
    _text(value, 'lý do thay đổi', 10, 2000, multiline: true);
