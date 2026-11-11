import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/realtime_hub.dart';
import '../../../../core/network/request_id.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

class ProductCategoryCubit extends LoadCubit<List<ProductCategoryNode>> {
  ProductCategoryCubit(this.repository) : super(repository.productCategories);
  final NetworkingRepository repository;
  Future<void> refresh() {
    repository.clearProductCategoryCache();
    return load();
  }
}

// ── Connection detail and lifecycle ────────────────────────────────────────────────────

final class ConnectionDetailState {
  const ConnectionDetailState({
    this.detail,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final ConnectionDetail? detail;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class ConnectionDetailCubit extends Cubit<ConnectionDetailState> {
  ConnectionDetailCubit(this._repository, this.companyId, this._connectionId)
    : super(const ConnectionDetailState()) {
    _statusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!state.loading && !state.busy) load(silent: true);
    });
  }
  Timer? _statusTimer;
  int _loadVersion = 0;
  bool _refreshing = false;
  final NetworkingRepository _repository;
  final String companyId;
  final String _connectionId;

  Future<void> load({AppFailure? keepActionFailure, bool silent = false}) async {
    if (silent && _refreshing) return;
    final version = ++_loadVersion;
    _refreshing = true;
    if (!silent) {
      emit(ConnectionDetailState(detail: state.detail, actionFailure: keepActionFailure));
    }
    try {
      final detail = await _repository.connection(companyId, _connectionId);
      if (!isClosed && version == _loadVersion) {
        emit(
          ConnectionDetailState(detail: detail, loading: false, actionFailure: keepActionFailure),
        );
      }
    } catch (error) {
      if (!isClosed && version == _loadVersion) {
        emit(
          ConnectionDetailState(
            detail: state.detail,
            loading: false,
            failure: communityFailure(error),
          ),
        );
      }
    } finally {
      if (version == _loadVersion) _refreshing = false;
    }
  }

  /// Sends the current version; a version conflict reloads the latest state and explains why.
  Future<void> transition(String command, {String? tenantId}) async {
    final detail = state.detail;
    if (detail == null || state.busy) return;
    ++_loadVersion;
    _refreshing = false;
    emit(ConnectionDetailState(detail: detail, loading: false, busy: true));
    try {
      if (command == 'request-again') {
        if (tenantId == null) {
          throw const AppFailure(
            FailureCategory.validation,
            code: 'MEMBERSHIP_BENEFIT_TENANT_REQUIRED',
          );
        }
        await _repository.requestConnection(
          companyId,
          tenantId: tenantId,
          targetCompanyId: detail.connection.counterpartOf(companyId),
          sourceType: 'DIRECT',
        );
      } else {
        await _repository.transition(companyId, detail.connection, command);
      }
      if (!isClosed) await load();
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await load(keepActionFailure: failure);
      } else {
        emit(ConnectionDetailState(detail: detail, loading: false, actionFailure: failure));
      }
    }
  }

  @override
  Future<void> close() {
    _statusTimer?.cancel();
    return super.close();
  }
}

// ── Private conversation (realtime hub; HTTP polling only while the hub is unavailable) ──

final class ConversationState {
  const ConversationState({
    this.conversation,
    this.messages = const [],
    this.loading = true,
    this.sending = false,
    this.failure,
    this.actionFailure,
    this.hasMore = false,
    this.loadingOlder = false,
  });
  final Conversation? conversation;

  /// Oldest first, for display.
  final List<ChatMessage> messages;
  final bool hasMore, loadingOlder;
  final bool loading;
  final bool sending;
  final AppFailure? failure;
  final AppFailure? actionFailure;

  ConversationState copy({
    Conversation? conversation,
    List<ChatMessage>? messages,
    bool? loading,
    bool? sending,
    AppFailure? failure,
    AppFailure? actionFailure,
    bool? hasMore,
    bool? loadingOlder,
  }) => ConversationState(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    failure: failure,
    actionFailure: actionFailure,
    hasMore: hasMore ?? this.hasMore,
    loadingOlder: loadingOlder ?? this.loadingOlder,
  );
}

class ConversationCubit extends Cubit<ConversationState> {
  ConversationCubit(
    this._repository,
    this._companyId,
    this._connectionId, {
    this.pollInterval = const Duration(seconds: 10),
  }) : super(const ConversationState());
  final NetworkingRepository _repository;
  final String _companyId;
  final String _connectionId;
  final Duration pollInterval;
  final _acknowledged = <String>{};
  String? _clearRequestId;
  int _historyVersion = 0;
  int _nextPage = 2;
  bool _refreshing = false;
  Timer? _timer;
  RealtimeSubscription? _realtime;
  StreamSubscription<bool>? _connection;

  Future<void> load() async {
    emit(state.copy(loading: true));
    try {
      final conversation = await _repository.conversation(_companyId, _connectionId);
      if (isClosed) return;
      if (conversation == null) {
        emit(const ConversationState(loading: false));
        return;
      }
      emit(state.copy(conversation: conversation));
      await refreshMessages();
      _startPolling();
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    }
  }

  Future<void> open() async {
    if (state.sending) return;
    emit(state.copy(sending: true, loading: false));
    try {
      final conversation = await _repository.openConversation(_companyId, _connectionId);
      if (isClosed) return;
      emit(ConversationState(conversation: conversation, loading: false));
      _startPolling();
    } catch (error) {
      if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
    }
  }

  Future<void> refreshMessages() async {
    final conversation = state.conversation;
    if (conversation == null || _refreshing || state.loadingOlder) return;
    _refreshing = true;
    final version = _historyVersion;
    try {
      final result = await _repository.messages(_companyId, conversation.conversationId);
      if (isClosed || version != _historyVersion) return;
      final knownIds = state.messages.map((message) => message.messageId).toSet();
      // A burst larger than one page (or a clear from another session) invalidates the offset.
      // Restart from the latest page instead of leaving a gap or retaining cleared messages.
      final disjoint =
          knownIds.isNotEmpty &&
          result.items.isNotEmpty &&
          !result.items.any((message) => knownIds.contains(message.messageId));
      final replaced = result.totalCount < state.messages.length || disjoint;
      if (replaced) _nextPage = 2;
      final merged = _mergeMessages(result.items, replace: replaced);
      emit(
        state.copy(messages: merged, loading: false, hasMore: merged.length < result.totalCount),
      );
      _markPartnerMessagesRead(conversation, result.items);
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    } finally {
      _refreshing = false;
    }
  }

  List<ChatMessage> _mergeMessages(List<ChatMessage> incoming, {bool replace = false}) {
    final byId = {
      for (final message in [if (!replace) ...state.messages, ...incoming])
        message.messageId: message,
    };
    return byId.values.toList()..sort((a, b) {
      final order = (a.sentAt?.millisecondsSinceEpoch ?? 0).compareTo(
        b.sentAt?.millisecondsSinceEpoch ?? 0,
      );
      return order != 0 ? order : a.messageId.compareTo(b.messageId);
    });
  }

  Future<void> loadOlder() async {
    final conversation = state.conversation;
    if (conversation == null ||
        !state.hasMore ||
        state.loadingOlder ||
        state.sending ||
        _refreshing) {
      return;
    }
    final version = _historyVersion;
    emit(state.copy(loadingOlder: true));
    try {
      final result = await _repository.messages(
        _companyId,
        conversation.conversationId,
        page: _nextPage,
      );
      if (isClosed || version != _historyVersion) return;
      _nextPage++;
      final merged = _mergeMessages(result.items);
      emit(
        state.copy(
          messages: merged,
          loadingOlder: false,
          hasMore: result.items.isNotEmpty && merged.length < result.totalCount,
        ),
      );
      _markPartnerMessagesRead(conversation, result.items);
    } catch (error) {
      if (!isClosed && version == _historyVersion) {
        emit(state.copy(loadingOlder: false, actionFailure: communityFailure(error)));
      }
    }
  }

  /// Only the partner's messages are acknowledged; the Backend rejects receipts on own messages.
  void _markPartnerMessagesRead(Conversation conversation, List<ChatMessage> messages) {
    for (final message in messages) {
      if (message.sentBy(_companyId) || message.readAt != null) continue;
      if (!_acknowledged.add(message.messageId)) continue;
      _repository
          .markRead(_companyId, conversation.conversationId, message.messageId)
          .catchError((Object _) => _acknowledged.remove(message.messageId));
    }
  }

  Future<bool> clearHistory() async {
    final conversation = state.conversation;
    if (conversation == null || state.sending || state.loadingOlder) return false;
    _clearRequestId ??= newClientRequestId();
    emit(state.copy(sending: true));
    try {
      await _repository.clearConversationHistory(
        _companyId,
        conversation.conversationId,
        _clearRequestId!,
      );
      if (isClosed) return true;
      _historyVersion++;
      _nextPage = 2;
      _clearRequestId = null;
      _acknowledged.clear();
      emit(state.copy(messages: const [], sending: false, hasMore: false, loadingOlder: false));
      await refreshMessages();
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
      return false;
    }
  }

  Future<bool> send(String text, {List<ChatDraftFile> files = const []}) async {
    final conversation = state.conversation;
    final content = text.trim();
    if (conversation == null || (content.isEmpty && files.isEmpty) || state.sending) return false;
    emit(state.copy(sending: true));
    try {
      if (files.isEmpty) {
        await _repository.sendMessage(_companyId, conversation.conversationId, content);
      } else {
        await _repository.sendMessageFiles(_companyId, conversation.conversationId, content, files);
      }
      if (isClosed) return true;
      emit(state.copy(sending: false));
      await refreshMessages();
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
      return false;
    }
  }

  /// Prefers the realtime hub; polls over HTTP only when it is unavailable or disconnected.
  void _startPolling() {
    final conversation = state.conversation;
    if (conversation == null) return;
    _poll(true);
    if (_realtime != null) return;
    _repository.watchConversation(conversation.conversationId, refreshMessages).then((
      subscription,
    ) {
      if (subscription == null) return;
      if (isClosed) {
        subscription.cancel();
        return;
      }
      _realtime = subscription;
      _poll(false);
      _connection = _repository.hub?.connection.listen((connected) {
        if (isClosed) return;
        _poll(!connected);
        // Catch up on anything sent while the hub was reconnecting.
        if (connected) refreshMessages();
      });
    });
  }

  void _poll(bool enabled) {
    _timer?.cancel();
    _timer = enabled ? Timer.periodic(pollInterval, (_) => refreshMessages()) : null;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _connection?.cancel();
    _realtime?.cancel();
    return super.close();
  }
}

// ── Meeting proposal ───────────────────────────────────────────────────────────────────

final class MeetingProposalState {
  const MeetingProposalState({
    this.candidates = const [],
    this.candidateNames = const {},
    this.loading = true,
    this.submitting = false,
    this.failure,
    this.createdMeetingId,
  });
  final List<String> candidates;
  final Map<String, String> candidateNames;
  final bool loading;
  final bool submitting;
  final AppFailure? failure;
  final String? createdMeetingId;
}

/// Invites only the connected counterpart representatives verified by IAM through the Backend.
class MeetingProposalCubit extends Cubit<MeetingProposalState> {
  MeetingProposalCubit(this._repository, this._companyId, this._detail)
    : super(const MeetingProposalState());
  final NetworkingRepository _repository;
  final String _companyId;
  final ConnectionDetail _detail;

  Future<void> load() async {
    try {
      final people = await _repository.connectionParticipants(
        _companyId,
        _detail.connection.connectionId,
      );
      if (isClosed) return;
      emit(
        MeetingProposalState(
          candidates: people.map((x) => x.accountId).toList(),
          candidateNames: {
            for (final person in people) person.accountId.toLowerCase(): person.displayName,
          },
          loading: false,
        ),
      );
    } catch (error) {
      if (!isClosed) emit(MeetingProposalState(loading: false, failure: communityFailure(error)));
    }
  }

  Future<void> submit({
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    required List<String> invited,
    String? tenantId,
    String? description,
    String? meetingUrl,
    String? locationText,
  }) async {
    if (state.submitting) return;
    emit(
      MeetingProposalState(
        candidates: state.candidates,
        candidateNames: state.candidateNames,
        loading: false,
        submitting: true,
      ),
    );
    final counterpart = _detail.connection.counterpartOf(_companyId);
    try {
      final id = await _repository.createMeeting(
        _companyId,
        _detail.connection.connectionId,
        title: title,
        meetingType: meetingType,
        startsAt: startsAt,
        endsAt: endsAt,
        description: description,
        meetingUrl: meetingUrl,
        locationText: locationText,
        tenantId: tenantId,
        invited: [for (final accountId in invited) (companyId: counterpart, accountId: accountId)],
      );
      if (!isClosed) {
        emit(
          MeetingProposalState(
            candidates: state.candidates,
            candidateNames: state.candidateNames,
            loading: false,
            createdMeetingId: id,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MeetingProposalState(
            candidates: state.candidates,
            candidateNames: state.candidateNames,
            loading: false,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }
}

// ── Meeting detail ─────────────────────────────────────────────────────────────────────

final class MeetingState {
  const MeetingState({
    this.meeting,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final Meeting? meeting;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class MeetingCubit extends Cubit<MeetingState> {
  MeetingCubit(this._repository, this._companyId, this._meetingId) : super(const MeetingState());
  final NetworkingRepository _repository;
  final String _companyId;
  final String _meetingId;

  Future<void> load({AppFailure? keepActionFailure}) async {
    emit(MeetingState(meeting: state.meeting, actionFailure: keepActionFailure));
    try {
      final meeting = await _repository.meeting(_companyId, _meetingId);
      if (!isClosed) {
        emit(MeetingState(meeting: meeting, loading: false, actionFailure: keepActionFailure));
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MeetingState(meeting: state.meeting, loading: false, failure: communityFailure(error)),
        );
      }
    }
  }

  Future<void> _run(Future<void> Function(Meeting meeting) action) async {
    final meeting = state.meeting;
    if (meeting == null || state.busy) return;
    emit(MeetingState(meeting: meeting, loading: false, busy: true));
    try {
      await action(meeting);
      if (!isClosed) await load();
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await load(keepActionFailure: failure);
      } else {
        emit(MeetingState(meeting: meeting, loading: false, actionFailure: failure));
      }
    }
  }

  Future<void> respond(bool accept) =>
      _run((meeting) => _repository.respondMeeting(_companyId, meeting.meetingId, accept));
  Future<void> cancel() => _run((meeting) => _repository.endMeeting(_companyId, meeting, 'cancel'));
  Future<void> complete() =>
      _run((meeting) => _repository.endMeeting(_companyId, meeting, 'complete'));
  Future<void> reschedule(DateTime startsAt, DateTime endsAt) =>
      _run((meeting) => _repository.rescheduleMeeting(_companyId, meeting, startsAt, endsAt));
}

// ── Business cards ─────────────────────────────────────────────────────────────────────

final class PersonalCardState {
  const PersonalCardState({this.card, this.busy = false, this.failure});
  final PersonalBusinessCardData? card;
  final bool busy;
  final AppFailure? failure;
}

class PersonalCardCubit extends Cubit<PersonalCardState> {
  PersonalCardCubit(this._repository, this._companyId) : super(const PersonalCardState());
  final NetworkingRepository _repository;
  final String _companyId;
  Future<void> load() async {
    if (state.busy) return;
    emit(PersonalCardState(card: state.card, busy: true));
    try {
      final card = await _repository.personalCard(_companyId);
      if (!isClosed) emit(PersonalCardState(card: card));
    } catch (error) {
      if (!isClosed) emit(PersonalCardState(failure: communityFailure(error)));
    }
  }
}

final class CardResolveState {
  const CardResolveState({this.preview, this.busy = false, this.failure, this.connection});
  final CardPreview? preview;
  final bool busy;
  final AppFailure? failure;
  final Connection? connection;
}

/// Resolves the QR scanned from another company; the token stays internal to the scan flow.
class CardResolveCubit extends Cubit<CardResolveState> {
  CardResolveCubit(this._repository, this._companyId, this._tenantId)
    : super(const CardResolveState());
  final NetworkingRepository _repository;
  final String _companyId;
  final String _tenantId;
  String _token = '';

  Future<void> resolve(String token) async {
    _token = token.trim();
    if (_token.isEmpty || state.busy) return;
    emit(const CardResolveState(busy: true));
    try {
      final preview = await _repository.resolveCard(_token);
      if (!isClosed) emit(CardResolveState(preview: preview));
    } catch (error) {
      if (!isClosed) emit(CardResolveState(failure: communityFailure(error)));
    }
  }

  Future<void> connect(String reason) async {
    final preview = state.preview;
    if (preview == null || state.busy) return;
    emit(CardResolveState(preview: preview, busy: true));
    try {
      final connection = await _repository.connectFromCard(
        _companyId,
        _token,
        _tenantId,
        reason.trim().isEmpty ? null : reason.trim(),
      );
      if (!isClosed) emit(CardResolveState(preview: preview, connection: connection));
    } catch (error) {
      if (!isClosed) emit(CardResolveState(preview: preview, failure: communityFailure(error)));
    }
  }
}

// ── One-shot command (save, connection request, revoke) ────────────────────────────────

final class CommandState<T> {
  const CommandState({this.result, this.busy = false, this.failure});
  final T? result;
  final bool busy;
  final AppFailure? failure;
}

class CommandCubit<T> extends Cubit<CommandState<T>> {
  CommandCubit() : super(CommandState<T>());

  Future<bool> run(Future<T> Function() action) async {
    if (state.busy) return false;
    emit(CommandState<T>(busy: true));
    try {
      final result = await action();
      if (!isClosed) emit(CommandState<T>(result: result));
      return true;
    } catch (error) {
      if (!isClosed) emit(CommandState<T>(failure: communityFailure(error)));
      return false;
    }
  }
}

// ── AI partner suggestions ──────────────────────────────────────────────────────────────

final class NeedRecommendationsState {
  const NeedRecommendationsState({
    this.data,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.hidden,
  });
  final StoredRecommendations? data;
  final bool loading;

  /// A recompute or dismissal is in flight.
  final bool busy;
  final AppFailure? failure;

  /// Partner just hidden by the owner, offered for undo.
  final RecommendedCompany? hidden;

  NeedRecommendationsState copy({
    StoredRecommendations? data,
    bool? loading,
    bool? busy,
    AppFailure? failure,
    bool clearFailure = false,
    RecommendedCompany? hidden,
    bool clearHidden = false,
  }) => NeedRecommendationsState(
    data: data ?? this.data,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: clearFailure ? null : failure ?? this.failure,
    hidden: clearHidden ? null : hidden ?? this.hidden,
  );
}

/// Stored suggestions of one own need in one association: re-reads while the Backend prepares or
/// refreshes the list (bounded), reports new partners as seen once, and supports hide/undo.
class NeedRecommendationsCubit extends Cubit<NeedRecommendationsState> {
  NeedRecommendationsCubit(
    this._repository,
    this._companyId,
    this._needId,
    this._tenantId, {
    this.pollInterval = const Duration(seconds: 15),
  }) : super(const NeedRecommendationsState());

  static const maxPolls = 20;
  final NetworkingRepository _repository;
  final String _companyId;
  final String _needId;
  final String _tenantId;
  final Duration pollInterval;
  Timer? _timer;
  int _polls = 0;
  final _seenReported = <String>{};

  RealtimeSubscription? _realtime;
  bool _watching = false;

  Future<void> load() async {
    _timer?.cancel();
    emit(state.copy(loading: true, clearFailure: true));
    if (!_watching) {
      _watching = true;
      // The hub announces a newly stored list; re-read it immediately instead of waiting a poll.
      _repository
          .watchRecommendations(_companyId, () {
            if (!isClosed) {
              _polls = 0;
              load();
            }
          })
          .then((subscription) {
            if (isClosed) {
              subscription?.cancel();
            } else {
              _realtime = subscription;
            }
          });
    }
    try {
      final data = await _repository.needRecommendations(_companyId, _needId, tenantId: _tenantId);
      if (isClosed) return;
      emit(state.copy(data: data, loading: false));
      _reportSeen(data);
      if (data.waiting && _polls < maxPolls) {
        _timer = Timer(pollInterval, () {
          _polls++;
          if (!isClosed) load();
        });
      }
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    }
  }

  void _reportSeen(StoredRecommendations data) {
    final ids = data.items
        .where((item) => item.isNew && !_seenReported.contains(item.company.companyId))
        .map((item) => item.company.companyId)
        .toList();
    if (ids.isEmpty) return;
    _seenReported.addAll(ids);
    // Badges stay on this screen; only the displayed partners are marked seen.
    _repository.markRecommendationsSeen(_companyId, _needId, _tenantId, ids).catchError((Object _) {
      _seenReported.removeAll(ids);
    });
  }

  Future<void> recompute() => _command(() async {
    await _repository.recommendForNeed(_companyId, _needId, tenantId: _tenantId);
    _polls = 0;
    await load();
  });

  Future<void> dismiss(RecommendedCompany item) => _command(() async {
    await _repository.dismissRecommendation(_companyId, _needId, item.company.companyId);
    if (isClosed) return;
    final data = state.data;
    emit(state.copy(data: data?.without(item.company.companyId), hidden: item));
    _polls = 0;
    await load();
  });

  Future<void> restore() => _command(() async {
    final hidden = state.hidden;
    if (hidden == null) return;
    await _repository.restoreRecommendation(_companyId, _needId, hidden.company.companyId);
    if (isClosed) return;
    emit(state.copy(clearHidden: true));
    _polls = 0;
    await load();
  });

  Future<void> _command(Future<void> Function() action) async {
    if (state.busy) return;
    emit(state.copy(busy: true, clearFailure: true));
    try {
      await action();
      if (!isClosed) emit(state.copy(busy: false));
    } catch (error) {
      if (!isClosed) emit(state.copy(busy: false, failure: communityFailure(error)));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _realtime?.cancel();
    return super.close();
  }
}
