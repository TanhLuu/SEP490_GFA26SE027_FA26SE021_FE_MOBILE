import '../../../core/error/app_failure.dart';
import 'recommended_company.dart';

Map<String, dynamic> networkingMap(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> networkingList(Object? value) {
  if (value is! List) throw const AppFailure(FailureCategory.unexpected);
  return value.map(networkingMap).toList();
}

String networkingString(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! String || value.isEmpty) throw const AppFailure(FailureCategory.unexpected);
  return value;
}

String? networkingOptional(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? networkingDate(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String ? DateTime.tryParse(value) : null;
}

int networkingInt(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! num) throw const AppFailure(FailureCategory.unexpected);
  return value.toInt();
}

bool networkingSame(String a, String b) => a.toLowerCase() == b.toLowerCase();

/// `RecommendationsView.items`, best first.
List<RecommendedCompany> recommendationsFromJson(Object? json) => [
  for (final row in networkingList(networkingMap(json)['items'])) RecommendedCompany.fromJson(row),
]..sort((a, b) => a.rank.compareTo(b.rank));
