/// `dd/MM/yyyy HH:mm` in local time; null for missing values.
String? formatDateTime(DateTime? value) {
  if (value == null) return null;
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}
