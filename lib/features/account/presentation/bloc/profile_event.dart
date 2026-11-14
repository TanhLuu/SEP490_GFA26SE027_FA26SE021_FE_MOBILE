part of 'profile_bloc.dart';

sealed class ProfileEvent {
  const ProfileEvent();
}

final class ProfileSaveRequested extends ProfileEvent {
  const ProfileSaveRequested({required this.displayName, required this.phone});
  final String displayName;
  final String phone;
}
