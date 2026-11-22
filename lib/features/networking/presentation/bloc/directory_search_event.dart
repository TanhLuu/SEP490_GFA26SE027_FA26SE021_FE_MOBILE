part of 'directory_search_bloc.dart';

sealed class DirectorySearchEvent {
  const DirectorySearchEvent();
}

final class DirectorySearchSearchRequested extends DirectorySearchEvent {
  const DirectorySearchSearchRequested(this.query);
  final String query;
}
