part of 'connection_detail_bloc.dart';

sealed class ConnectionDetailEvent {
  const ConnectionDetailEvent();
}

final class ConnectionDetailLoadRequested extends ConnectionDetailEvent with Reply<void> {
  ConnectionDetailLoadRequested({this.keepActionFailure, this.silent = false});
  final AppFailure? keepActionFailure;
  final bool silent;
}

/// Sends the current version; a version conflict reloads the latest state and explains why.
final class ConnectionDetailTransitionRequested extends ConnectionDetailEvent with Reply<void> {
  ConnectionDetailTransitionRequested(
    this.command, {
    this.tenantId,
    this.reason,
    this.expectedVersion,
  });
  final String command;
  final String? tenantId;
  final String? reason;
  final int? expectedVersion;
}
