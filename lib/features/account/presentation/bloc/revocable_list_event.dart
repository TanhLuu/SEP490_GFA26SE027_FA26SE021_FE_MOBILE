part of 'revocable_list_bloc.dart';

sealed class RevocableListEvent {
  const RevocableListEvent();
}

final class RevocableListLoadRequested extends RevocableListEvent with Reply<void> {
  RevocableListLoadRequested();
}

final class RevocableListRevokeRequested extends RevocableListEvent with Reply<void> {
  RevocableListRevokeRequested(this.id);
  final String id;
}
