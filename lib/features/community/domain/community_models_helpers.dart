import '../../../core/error/app_failure.dart';

Map<String, dynamic> communityMap(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> communityList(Object? value) {
  if (value is! List) throw const AppFailure(FailureCategory.unexpected);
  return value.map(communityMap).toList();
}

String communityString(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! String) throw const AppFailure(FailureCategory.unexpected);
  return value;
}

String? communityOptional(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? communityDate(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String ? DateTime.tryParse(value) : null;
}

DateTime communityRequiredDate(Map<String, dynamic> row, String key) =>
    communityDate(row, key) ?? (throw const AppFailure(FailureCategory.unexpected));

int communityInt(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! num) throw const AppFailure(FailureCategory.unexpected);
  return value.toInt();
}

bool communityBool(Map<String, dynamic> row, String key) => row[key] == true;

String votingDecisionLabel(String rule) => switch (rule) {
  'NONE' => 'Chỉ thống kê kết quả',
  'HIGHEST_VOTES' => 'Phương án nhiều phiếu nhất',
  'SIMPLE_MAJORITY' => 'Quá bán (trên 50%)',
  'SUPERMAJORITY_PERCENT' => 'Đạt tỷ lệ quy định',
  _ => rule,
};
