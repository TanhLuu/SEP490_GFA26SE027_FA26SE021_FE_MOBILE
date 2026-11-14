const businessHomeWeekdays = [
  'THỨ HAI',
  'THỨ BA',
  'THỨ TƯ',
  'THỨ NĂM',
  'THỨ SÁU',
  'THỨ BẢY',
  'CHỦ NHẬT',
];

/// One thing coming up: its date (or none), title, a quiet line with an optional highlighted
/// part, and where it opens.
typedef BusinessHomeUpcomingItem = ({
  DateTime? date,
  String title,
  String detail,
  String? flag,
  String path,
});

String businessHomeTime(DateTime at) =>
    '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
