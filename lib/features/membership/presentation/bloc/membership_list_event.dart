part of 'membership_list_bloc.dart';

sealed class MembershipListEvent {
  const MembershipListEvent();
}

final class MembershipListLoadRequested extends MembershipListEvent with Reply<void> {
  MembershipListLoadRequested({this.more = false});
  final bool more;
}

final class MembershipListRespondRequested extends MembershipListEvent with Reply<void> {
  MembershipListRespondRequested(this.id, this.accept);
  final String id;
  final bool accept;
}
