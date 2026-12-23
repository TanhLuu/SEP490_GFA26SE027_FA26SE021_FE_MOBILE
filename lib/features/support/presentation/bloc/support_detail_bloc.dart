import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/network/request_id.dart';
import '../../domain/support_draft_image.dart';
import '../../domain/support_models.dart';
import '../../domain/support_repository.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'support_detail_event.dart';

final class SupportDetailState {
  const SupportDetailState({
    this.request,
    this.messages = const [],
    this.images = const [],
    this.page = 1,
    this.total = 0,
    this.loading = false,
    this.busy = false,
    this.uncertain = false,
    this.lastAuthor,
    this.error,
    this.sentCount = 0,
  });
  final SupportRequest? request;
  final List<SupportMessage> messages;
  final List<SupportDraftImage> images;
  final int page, total, sentCount;
  final bool loading, busy, uncertain;
  final String? lastAuthor, error;
  bool get myTurn => uncertain || lastAuthor != 'BUSINESS';
  bool get canReply => request != null && request!.open && myTurn;

  SupportDetailState copyWith({
    SupportRequest? request,
    List<SupportMessage>? messages,
    List<SupportDraftImage>? images,
    int? page,
    int? total,
    int? sentCount,
    bool? loading,
    bool? busy,
    bool? uncertain,
    String? lastAuthor,
    String? error,
    bool clearError = false,
    bool clearLastAuthor = false,
  }) => SupportDetailState(
    request: request ?? this.request,
    messages: messages ?? this.messages,
    images: images ?? this.images,
    page: page ?? this.page,
    total: total ?? this.total,
    sentCount: sentCount ?? this.sentCount,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    uncertain: uncertain ?? this.uncertain,
    lastAuthor: clearLastAuthor ? null : lastAuthor ?? this.lastAuthor,
    error: clearError ? null : error ?? this.error,
  );
}

class SupportDetailBloc extends Bloc<SupportDetailEvent, SupportDetailState> {
  SupportDetailBloc(this.repository, this.companyId, this.requestId)
    : super(const SupportDetailState()) {
    on<SupportDetailLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<SupportDetailAddImageRequested>(_onAddImage);
    on<SupportDetailRemoveImageRequested>(_onRemoveImage);
    on<SupportDetailImageErrorRequested>(_onImageError);
    on<SupportDetailClearErrorRequested>(_onClearError);
    on<SupportDetailSendRequested>(_onSend);
  }
  final SupportRepository repository;
  final String? companyId;
  final String requestId;
  final _uploaded = <SupportDraftImage, String>{};
  ({String id, String fingerprint})? _pending;
  String? _pendingAction;
  int? _pendingVersion;

  /// Reads the user asked for; a quiet one started before the newest of them is out of date.
  int _reads = 0;

  Future<void> _onLoad(SupportDetailLoadRequested event, Emitter<SupportDetailState> emit) async {
    final SupportDetailLoadRequested(:page, :quiet) = event;
    final company = companyId;
    if (company == null || state.loading) return;
    if (quiet && !_idle) return;
    final reads = quiet ? _reads : ++_reads;
    final sent = state.sentCount;
    if (!quiet) emit(state.copyWith(loading: true));
    try {
      final request = await repository.detail(company, requestId);
      final messages = await repository.messages(company, requestId, page: page ?? state.page);
      if (isClosed) return;
      if (quiet && (!_idle || reads != _reads || sent != state.sentCount)) return;
      final author = messages.page == 1
          ? messages.items
                .map((message) => message.authorRole)
                .where((role) => role.isNotEmpty && role != 'SYSTEM')
                .firstOrNull
          : state.lastAuthor;
      emit(
        state.copyWith(
          request: request,
          messages: messages.items.reversed.toList(),
          lastAuthor: author,
          clearLastAuthor: messages.page == 1 && author == null,
          page: messages.page,
          total: messages.total,
          clearError: !quiet,
        ),
      );
    } catch (error) {
      if (!isClosed && !quiet) emit(state.copyWith(error: _message(error)));
    } finally {
      if (!isClosed && !quiet) emit(state.copyWith(loading: false));
    }
  }

  /// Nothing on the page would be disturbed by newer data: the newest messages are shown and no
  /// reply is on its way.
  bool get _idle => state.page == 1 && !state.loading && !state.busy && !state.uncertain;

  void _onAddImage(SupportDetailAddImageRequested event, Emitter<SupportDetailState> emit) {
    final SupportDetailAddImageRequested(:image) = event;
    if (state.busy || state.uncertain || state.images.length >= 3) return;
    emit(state.copyWith(images: [...state.images, image]));
  }

  void _onRemoveImage(SupportDetailRemoveImageRequested event, Emitter<SupportDetailState> emit) {
    final SupportDetailRemoveImageRequested(:image) = event;
    if (state.busy || state.uncertain) return;
    _uploaded.remove(image);
    emit(state.copyWith(images: [...state.images]..remove(image)));
  }

  void _onImageError(SupportDetailImageErrorRequested event, Emitter<SupportDetailState> emit) {
    final SupportDetailImageErrorRequested(:message) = event;
    return emit(state.copyWith(error: message));
  }

  void _onClearError(SupportDetailClearErrorRequested event, Emitter<SupportDetailState> emit) =>
      emit(state.copyWith(clearError: true));

  Future<void> _onSend(SupportDetailSendRequested event, Emitter<SupportDetailState> emit) async {
    final action = event.action;
    var body = event.body;
    final company = companyId;
    final request = state.request;
    if (company == null || request == null || state.busy || state.loading || !state.canReply) {
      return;
    }
    final command = state.uncertain ? _pendingAction! : action;
    final version = state.uncertain ? _pendingVersion! : request.version;
    if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
    body = body.trim();
    if (body.isEmpty) {
      emit(state.copyWith(error: 'Vui lòng nhập nội dung.'));
      return;
    }
    final images = state.images;
    final fingerprint =
        '$command\u0000$body\u0000${images.map((image) => '${image.name}:${identityHashCode(image)}').join(',')}';
    if (_pending?.fingerprint != fingerprint) {
      _pending = (id: newClientRequestId(), fingerprint: fingerprint);
    }
    _pendingAction = command;
    _pendingVersion = version;
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final attachments = <String>[];
      for (final image in images) {
        final attachment =
            _uploaded[image] ?? await repository.uploadImage(company, requestId, image);
        _uploaded[image] = attachment;
        attachments.add(attachment);
      }
      if (isClosed) return;
      await repository.send(
        company,
        requestId,
        command,
        body,
        version,
        _pending!.id,
        attachmentIds: attachments,
      );
      if (isClosed) return;
      _pending = null;
      _pendingAction = null;
      _pendingVersion = null;
      _uploaded.clear();
      emit(state.copyWith(images: const [], uncertain: false, sentCount: state.sentCount + 1));
      await _onLoad(SupportDetailLoadRequested(page: 1), emit);
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            error: _message(error),
            uncertain:
                error is AppFailure &&
                (error.category == FailureCategory.network ||
                    error.category == FailureCategory.server),
          ),
        );
        if (error is AppFailure && error.category == FailureCategory.conflict) {
          await _onLoad(SupportDetailLoadRequested(), emit);
        }
      }
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }

  static String _message(Object error) =>
      error is AppFailure ? failureMessage(error) : 'Đã xảy ra lỗi. Vui lòng thử lại.';
}
