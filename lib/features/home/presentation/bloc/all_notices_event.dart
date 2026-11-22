part of 'all_notices_bloc.dart';

sealed class AllNoticesEvent {
  const AllNoticesEvent();
}

final class AllNoticesLoadRequested extends AllNoticesEvent with Reply<void> {
  AllNoticesLoadRequested();
}

final class AllNoticesMoreRequested extends AllNoticesEvent with Reply<void> {
  AllNoticesMoreRequested();
}

final class AllNoticesFilterChanged extends AllNoticesEvent {
  const AllNoticesFilterChanged(this.tenantId);

  /// Null for every association.
  final String? tenantId;
}

final class AllNoticesUnreadToggled extends AllNoticesEvent {
  const AllNoticesUnreadToggled();
}

/// The owner opened a notice: it is read now.
final class AllNoticesNoticeRead extends AllNoticesEvent {
  const AllNoticesNoticeRead(this.noticeId);
  final String noticeId;
}
