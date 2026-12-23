part of 'support_detail_bloc.dart';

sealed class SupportDetailEvent {
  const SupportDetailEvent();
}

final class SupportDetailLoadRequested extends SupportDetailEvent with Reply<void> {
  SupportDetailLoadRequested({this.page, this.quiet = false});
  final int? page;

  /// The timed re-read while the page is open: no progress bar, no error, and its answer is dropped
  /// when the user has done something meanwhile.
  final bool quiet;
}

final class SupportDetailAddImageRequested extends SupportDetailEvent {
  const SupportDetailAddImageRequested(this.image);
  final SupportDraftImage image;
}

final class SupportDetailRemoveImageRequested extends SupportDetailEvent {
  const SupportDetailRemoveImageRequested(this.image);
  final SupportDraftImage image;
}

final class SupportDetailImageErrorRequested extends SupportDetailEvent {
  const SupportDetailImageErrorRequested(this.message);
  final String message;
}

final class SupportDetailClearErrorRequested extends SupportDetailEvent {
  const SupportDetailClearErrorRequested();
}

final class SupportDetailSendRequested extends SupportDetailEvent {
  const SupportDetailSendRequested(this.body, {this.action = 'messages'});
  final String body;
  final String action;
}
