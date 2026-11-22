part of 'member_detail_bloc.dart';

sealed class MemberDetailEvent {
  const MemberDetailEvent();
}

final class MemberDetailLoadRequested extends MemberDetailEvent with Reply<void> {
  MemberDetailLoadRequested();
}

final class MemberDetailLeaveRequested extends MemberDetailEvent with Reply<void> {
  MemberDetailLeaveRequested();
}

/// A pending purchase blocked leaving: confirm cancellation and leave in one request. The refusal asked for a
/// reload, so the current version is read first.
final class MemberDetailLeaveCancellingPendingRequested extends MemberDetailEvent with Reply<void> {
  MemberDetailLeaveCancellingPendingRequested();
}
