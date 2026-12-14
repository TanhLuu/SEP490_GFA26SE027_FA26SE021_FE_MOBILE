part of 'connection_request_bloc.dart';

sealed class ConnectionRequestEvent {
  const ConnectionRequestEvent();
}

final class ConnectionRequestSendRequested extends ConnectionRequestEvent with Reply<bool> {
  ConnectionRequestSendRequested({
    required this.tenant,
    required this.target,
    required this.sourceType,
    this.sourceRefId,
    this.reason,
  });
  final String tenant;
  final String target;
  final String sourceType;
  final String? sourceRefId;
  final String? reason;
}

final class ConnectionRequestResetRequested extends ConnectionRequestEvent {
  const ConnectionRequestResetRequested();
}

final class ConnectionRespondRequested extends ConnectionRequestEvent with Reply<bool> {
  ConnectionRespondRequested(this.connection, this.command);
  final CompanyConnection connection;
  final String command;
}
