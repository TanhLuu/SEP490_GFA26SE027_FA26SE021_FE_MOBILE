part of 'mobile_push_bloc.dart';

sealed class MobilePushEvent {
  const MobilePushEvent();
}

final class MobilePushBindRequested extends MobilePushEvent {
  const MobilePushBindRequested(this.account);
  final String account;
}

final class MobilePushEnableRequested extends MobilePushEvent {
  const MobilePushEnableRequested();
}

final class MobilePushDisableRequested extends MobilePushEvent {
  const MobilePushDisableRequested();
}

/// Called before IAM logout; unregistering cannot prevent local sign-out.
final class MobilePushBeforeSignOutRequested extends MobilePushEvent with Reply<void> {
  MobilePushBeforeSignOutRequested({this.allDevices = false});
  final bool allDevices;
}

/// The session is already invalid; never try its bearer token again.
final class MobilePushSignedOutRequested extends MobilePushEvent {
  const MobilePushSignedOutRequested();
}

final class MobilePushResumeRequested extends MobilePushEvent {
  const MobilePushResumeRequested();
}

/// The device obtained a push installation id (Firebase); it is registered for the account.
final class _DeviceRegistered extends MobilePushEvent {
  const _DeviceRegistered(this.fid);
  final String fid;
}

final class _RegistrationFailed extends MobilePushEvent {
  const _RegistrationFailed();
}

/// A push was tapped; the notification opens once the account is known.
final class _NotificationTapped extends MobilePushEvent {
  const _NotificationTapped();
}
