part of 'community_scope_bloc.dart';

sealed class CommunityScopeEvent {
  const CommunityScopeEvent();
}

final class CommunityScopeLoadRequested extends CommunityScopeEvent with Reply<void> {
  CommunityScopeLoadRequested();
}

final class CommunityScopeSelectRequested extends CommunityScopeEvent {
  const CommunityScopeSelectRequested(this.tenantId);
  final String tenantId;
}
