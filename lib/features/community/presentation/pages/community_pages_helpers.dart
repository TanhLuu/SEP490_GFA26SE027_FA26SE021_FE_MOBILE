/// "Hiệp hội Doanh nghiệp Hòa Bình (HBBA)" → "HBBA"; otherwise the last two words.
String shortAssociationName(String name) {
  final short = RegExp(r'\(([^)]+)\)\s*$').firstMatch(name)?.group(1)?.trim();
  if (short != null && short.isNotEmpty) return short;
  final words = name.trim().split(RegExp(r'\s+'));
  return words.length <= 2 ? name.trim() : words.sublist(words.length - 2).join(' ');
}
