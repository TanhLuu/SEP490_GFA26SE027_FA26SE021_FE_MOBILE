import 'trade_details.dart';

const _plain = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
  '2': '²',
  '3': '³',
};
final _fold = {
  for (final entry in _plain.entries)
    for (final char in entry.value.split('')) char: entry.key,
};

/// Lower case without Vietnamese diacritics ("tan" finds "tấn"); superscripts become digits, so
/// "m2" finds "m²" and "m3" finds "m³".
String foldUnitText(String value) =>
    value.toLowerCase().trim().split('').map((char) => _fold[char] ?? char).join();

/// Everyday names of the units seeded by the Backend migration, keyed by their stable code.
const _aliases = {
  'DVT-STD-KG': ['ký', 'kí', 'kilogram'],
  'DVT-STD-G': ['gam', 'gram'],
  'DVT-STD-L': ['lit', 'liter'],
  'DVT-STD-M3': ['khối', 'mét khối'],
  'DVT-STD-M': ['mét', 'mét dài', 'md'],
  'DVT-STD-M2': ['mét vuông'],
  'DVT-STD-HA': ['hecta', 'héc ta'],
  'DVT-STD-KWH': ['số điện', 'điện'],
  'DVT-STD-C20': ['cont 20', 'container 20'],
  'DVT-STD-C40': ['cont 40', 'container 40'],
};

/// Units matching [term] by name or everyday name; exact names first, then names starting with it.
List<MeasurementUnit> rankUnits(List<MeasurementUnit> units, String term) {
  final query = foldUnitText(term);
  if (query.isEmpty) return units;
  int score(MeasurementUnit unit) {
    final name = foldUnitText(unit.name);
    return name == query ? 0 : (name.startsWith(query) ? 1 : 2);
  }

  final found = units
      .where(
        (unit) =>
            [unit.name, ...?_aliases[unit.code]].any((name) => foldUnitText(name).contains(query)),
      )
      .toList();
  found.sort((a, b) {
    final byScore = score(a).compareTo(score(b));
    return byScore != 0 ? byScore : a.name.compareTo(b.name);
  });
  return found;
}

/// Units chosen during this app session, newest first (no extra storage dependency).
final class RecentUnits {
  RecentUnits._();
  static final _ids = <String>[];
  static List<String> get ids => List.unmodifiable(_ids);
  static void remember(String id) {
    _ids
      ..remove(id)
      ..insert(0, id);
    if (_ids.length > 6) _ids.removeLast();
  }
}
