part of 'membership_allowances_bloc.dart';

sealed class MembershipAllowancesEvent {
  const MembershipAllowancesEvent();
}

final class MembershipAllowancesLoadRequested extends MembershipAllowancesEvent {
  const MembershipAllowancesLoadRequested();
}
