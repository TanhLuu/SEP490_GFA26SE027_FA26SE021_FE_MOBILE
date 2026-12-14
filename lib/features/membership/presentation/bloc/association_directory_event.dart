part of 'association_directory_bloc.dart';

sealed class AssociationDirectoryEvent {
  const AssociationDirectoryEvent();
}

final class AssociationDirectoryLoadRequested extends AssociationDirectoryEvent {
  const AssociationDirectoryLoadRequested({this.search, this.more = false, this.debounce = false});
  final String? search;
  final bool more;
  final bool debounce;
}
