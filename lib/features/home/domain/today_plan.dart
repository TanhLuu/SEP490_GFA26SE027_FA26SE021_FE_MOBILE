/// What a line of the "Hôm nay" timeline is about; it picks the icon and the tone.
enum TodayKind {
  meeting,
  event,
  vote,
  survey,
  fee,
  plan,
  term,
  post,
  connection,
  application,
  invitation,
  documents,
  suspension,
}

/// Where a dated line stands against now: not started, running between its start and its end, or
/// over. A line without an end (a vote or survey deadline) is over once its moment passes.
enum TodayTiming { upcoming, live, ended }

/// One thing of the day: a scheduled moment ([at]) or a task without a time.
final class TodayItem {
  const TodayItem({
    required this.kind,
    required this.title,
    required this.detail,
    required this.path,
    this.at,
    this.endsAt,
    this.flag,
    this.tenantId,
    this.source,
    this.sourceTenantId,
    this.waits = true,
  });

  final TodayKind kind;
  final String title;
  final String detail;

  /// Where the line opens; community paths are read in the association [tenantId].
  final String path;
  final DateTime? at;

  /// When an event or a meeting ends; null for a deadline.
  final DateTime? endsAt;

  TodayTiming timingAt(DateTime now) {
    final at = this.at;
    if (at == null || now.isBefore(at)) return TodayTiming.upcoming;
    final endsAt = this.endsAt;
    return endsAt != null && now.isBefore(endsAt) ? TodayTiming.live : TodayTiming.ended;
  }

  /// A short highlighted state, e.g. "chờ xác nhận".
  final String? flag;
  final String? tenantId;

  /// Where the line comes from, shown as a tag: an association name, or "Thị trường".
  final String? source;

  /// The association whose colour tints the tag when it differs from [tenantId] (a post shown in
  /// several associations is opened without switching association).
  final String? sourceTenantId;

  /// False when nothing is asked of the owner: a confirmed meeting, a vote that is not open yet.
  final bool waits;

  String? get tintTenantId => sourceTenantId ?? tenantId;

  /// What holds the company's or the membership's rights comes first among the tasks.
  bool get urgent => const {
    TodayKind.documents,
    TodayKind.suspension,
    TodayKind.fee,
    TodayKind.plan,
  }.contains(kind);
}

/// The week laid out for the Home page: every dated line in time order, the tasks without a
/// time (fees first) and what needs the owner now.
final class TodayPlan {
  TodayPlan({List<TodayItem> dated = const [], this.tasks = const [], DateTime? now})
    : dated = List.unmodifiable(dated),
      now = now ?? DateTime.now();

  factory TodayPlan.of(Iterable<TodayItem> items, DateTime now) {
    final dated = [
      for (final item in items)
        if (item.at != null) item,
    ]..sort((a, b) => a.at!.compareTo(b.at!));
    final tasks = [
      for (final item in items)
        if (item.at == null) item,
    ];
    return TodayPlan(
      dated: dated,
      tasks: [...tasks.where((t) => t.urgent), ...tasks.where((t) => !t.urgent)],
      now: now,
    );
  }

  final List<TodayItem> dated;
  final List<TodayItem> tasks;
  final DateTime now;

  static DateTime dayOf(DateTime at) => DateTime(at.year, at.month, at.day);

  DateTime get today => dayOf(now);

  /// Monday to Sunday of the current week.
  List<DateTime> get week => [
    for (var i = 0; i < 7; i++)
      DateTime(today.year, today.month, today.day - today.weekday + 1 + i),
  ];

  List<TodayItem> on(DateTime day) => [
    for (final item in dated)
      if (dayOf(item.at!) == dayOf(day)) item,
  ];

  /// The first dated line after [day], for a day without anything.
  TodayItem? nextAfter(DateTime day) {
    final end = DateTime(day.year, day.month, day.day + 1);
    return dated.where((item) => !item.at!.isBefore(end)).firstOrNull;
  }

  /// Votes and surveys closing within this many days are among the [actions].
  static const deadlineDays = 7;

  /// What needs the owner: the tasks, then the meetings to answer and the votes and surveys that
  /// close within [deadlineDays].
  List<TodayItem> get actions => [
    ...tasks.where((t) => t.urgent),
    for (final item in dated)
      if (item.waits && item.at!.isAfter(now) && _asks(item)) item,
    ...tasks.where((t) => !t.urgent),
  ];

  bool _asks(TodayItem item) => switch (item.kind) {
    TodayKind.meeting => true,
    TodayKind.vote ||
    TodayKind.survey => item.at!.difference(now) < const Duration(days: deadlineDays),
    _ => false,
  };

  int get todayCount => on(today).length;
}

/// An association notice to an owner, on "Hôm nay" with the association it comes from.
final class TodayNotice {
  const TodayNotice({
    required this.noticeId,
    required this.tenantId,
    required this.source,
    required this.title,
    required this.important,
    required this.unread,
    required this.at,
  });

  final String noticeId, tenantId, source, title;
  final bool important, unread;
  final DateTime at;

  TodayNotice read() => TodayNotice(
    noticeId: noticeId,
    tenantId: tenantId,
    source: source,
    title: title,
    important: important,
    unread: false,
    at: at,
  );

  /// Unread first, important first, then newest.
  static int order(TodayNotice a, TodayNotice b) {
    if (a.unread != b.unread) return a.unread ? -1 : 1;
    if (a.important != b.important) return a.important ? -1 : 1;
    return b.at.compareTo(a.at);
  }
}
