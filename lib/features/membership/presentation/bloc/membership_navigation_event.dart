part of 'membership_navigation_bloc.dart';

sealed class MembershipNavigationEvent {
  const MembershipNavigationEvent();
}

final class MembershipNavigationFindRequested extends MembershipNavigationEvent
    with Reply<String?> {
  MembershipNavigationFindRequested(this.tenantId);
  final String tenantId;
}
