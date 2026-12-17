part of 'introduction_action_bloc.dart';

sealed class IntroductionActionEvent {
  const IntroductionActionEvent();
}

final class IntroductionActionSendRequested extends IntroductionActionEvent with Reply<bool> {
  IntroductionActionSendRequested(this.tenant, this.from, this.to, this.message);
  final String tenant;
  final String? from;
  final String? to;
  final String message;
}

final class IntroductionActionRespondRequested extends IntroductionActionEvent with Reply<void> {
  IntroductionActionRespondRequested(this.id, this.accept, {required this.onChanged});
  final String id;
  final bool accept;
  final Future<void> Function() onChanged;
}

final class IntroductionActionConnectRequested extends IntroductionActionEvent with Reply<void> {
  IntroductionActionConnectRequested(
    this.tenant,
    this.target,
    this.introduction, {
    this.reason,
    required this.onConnected,
  });
  final String tenant;
  final String target;
  final String introduction;
  final String? reason;
  final Future<void> Function(Connection) onConnected;
}
