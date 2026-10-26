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
String? validateCompanyTax(String? supplied) {
  final value = supplied?.trim() ?? '';
  if (value.isEmpty) return 'Vui lòng nhập mã số thuế.';
  return RegExp(r'^[0-9]{10}$').hasMatch(value) ? null : 'Mã số thuế phải gồm đúng 10 chữ số.';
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
    return 'Nhập ngày hợp lệ từ 01/01/1900 đến hôm nay (YYYY-MM-DD).';
  }
  return null;
}

String? validateChangeReason(String? value) =>
    _text(value, 'lý do thay đổi', 10, 2000, multiline: true);
