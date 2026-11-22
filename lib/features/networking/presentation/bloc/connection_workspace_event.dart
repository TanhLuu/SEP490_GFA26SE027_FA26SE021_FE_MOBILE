part of 'connection_workspace_bloc.dart';

sealed class ConnectionWorkspaceEvent {
  const ConnectionWorkspaceEvent();
}

final class ConnectionWorkspaceRefreshRequested extends ConnectionWorkspaceEvent with Reply<void> {
  ConnectionWorkspaceRefreshRequested({this.sections});
  final Set<ConnectionSection>? sections;
}

final class ConnectionWorkspaceSearchRequested extends ConnectionWorkspaceEvent {
  const ConnectionWorkspaceSearchRequested(this.value, this.tenant);
  final String value;
  final String? tenant;
}

final class ConnectionWorkspaceLoadRequested extends ConnectionWorkspaceEvent {
  const ConnectionWorkspaceLoadRequested(this.section, {this.more = false, this.ifStale = false});
  final ConnectionSection section;
  final bool more;
  final bool ifStale;
}

final class ConnectionWorkspaceTransitionRequested extends ConnectionWorkspaceEvent
    with Reply<bool> {
  ConnectionWorkspaceTransitionRequested(this.connection, this.command);
  final Connection connection;
  final String command;
}
