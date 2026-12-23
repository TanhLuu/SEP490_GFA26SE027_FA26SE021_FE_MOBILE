/// Reads a number the way Vietnamese owners type it: "50.000" and "50 000" are fifty thousand,
/// "12,5" is twelve and a half. Returns null when the text is not a number.
///
/// With [money], "50,000" is also fifty thousand: no price has three decimals.
num? parseVietnamNumber(String text, {bool money = false}) {
  var value = text.replaceAll(RegExp(r'[\s\u00A0]|đ$'), '');
  if (!RegExp(r'^\d[\d.,]*$').hasMatch(value)) return null;
  final dot = value.lastIndexOf('.'), comma = value.lastIndexOf(',');
  if (dot >= 0 && comma >= 0) {
    // Both marks: the last one is the decimal mark, the other one groups thousands.
    final group = dot > comma ? ',' : '.', decimal = dot > comma ? '.' : ',';
    final parts = value.split(decimal);
    if (parts.length != 2 || !_grouped(parts.first, group)) return null;
    value = '${parts.first.replaceAll(group, '')}.${parts.last}';
  } else if (_grouped(value, '.')) {
    value = value.replaceAll('.', '');
  } else if (_grouped(value, ',') && (money || ','.allMatches(value).length > 1)) {
    value = value.replaceAll(',', '');
  } else {
    value = value.replaceAll(',', '.');
  }
  return value.endsWith('.') ? null : num.tryParse(value);
}

/// "1.234.567": groups of three after a first group that does not start with 0 ("0.125" is a decimal).
bool _grouped(String value, String mark) =>
    RegExp('^[1-9]\\d{0,2}(${RegExp.escape(mark)}\\d{3})+\$').hasMatch(value);

/// 50000 -> "50.000", 12.5 -> "12,5".
String formatVietnamNumber(num value) {
  final parts = value.toString().split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '$whole${parts.length > 1 && parts[1] != '0' ? ',${parts[1]}' : ''}';
}
