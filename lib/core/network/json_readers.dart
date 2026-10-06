import '../error/app_failure.dart';

typedef Json = Map<String, dynamic>;

Json jsonObject(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

List<Json> jsonRows(Object? value) {
  if (value is! List) throw const AppFailure(FailureCategory.unexpected);
  return value.map(jsonObject).toList();
}

String textOf(Json row, String key) => row[key]?.toString() ?? '';

int versionOf(Json row) {
  final version = row['version'];
  if (version is! int || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}

bool isReference(String value) =>
    RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value) &&
    value != '00000000-0000-0000-0000-000000000000';

final class ResultPage {
  const ResultPage(this.items, this.page, this.total);
  factory ResultPage.fromJson(Object? value, {String pageKey = 'page'}) {
    final row = jsonObject(value);
    return ResultPage(jsonRows(row['items']), row[pageKey] as int, row['total'] as int);
  }
  final List<Json> items;
  final int page;
  final int total;
  bool get hasMore => page * 20 < total;
}
