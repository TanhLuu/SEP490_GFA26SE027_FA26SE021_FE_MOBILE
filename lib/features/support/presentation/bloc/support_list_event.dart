part of 'support_list_bloc.dart';

sealed class SupportListEvent {
  const SupportListEvent();
}

final class SupportListLoadRequested extends SupportListEvent with Reply<void> {
  SupportListLoadRequested({this.page});
  final int? page;
}

final class SupportListLoadRecipientsRequested extends SupportListEvent with Reply<void> {
  SupportListLoadRecipientsRequested();
}

final class SupportListClearErrorRequested extends SupportListEvent {
  const SupportListClearErrorRequested();
}

final class SupportListReportErrorRequested extends SupportListEvent {
  const SupportListReportErrorRequested(this.error);
  final Object error;
}

final class SupportListCreateRequested extends SupportListEvent with Reply<String?> {
  SupportListCreateRequested(this.fields, this.images);
  final CreateSupportRequest fields;
  final List<SupportDraftImage> images;
}
