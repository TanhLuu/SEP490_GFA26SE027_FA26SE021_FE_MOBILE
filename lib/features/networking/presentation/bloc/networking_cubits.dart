import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/realtime_hub.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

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
    : super(const ConnectionDetailState());
  final NetworkingRepository _repository;
  final String companyId;
  final String _connectionId;

  Future<void> load({AppFailure? keepActionFailure}) async {
    emit(ConnectionDetailState(detail: state.detail, actionFailure: keepActionFailure));
    try {
      final detail = await _repository.connection(companyId, _connectionId);
      if (!isClosed) {
        emit(
          ConnectionDetailState(detail: detail, loading: false, actionFailure: keepActionFailure),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          ConnectionDetailState(
            detail: state.detail,
            loading: false,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }

  /// Sends the current version; a version conflict reloads the latest state and explains why.
  Future<void> transition(String command, {String? reason}) async {
    final detail = state.detail;
    if (detail == null || state.busy) return;
    emit(ConnectionDetailState(detail: detail, loading: false, busy: true));
    try {
      await _repository.transition(companyId, detail.connection, command, reason: reason);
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
  });
  final Conversation? conversation;

  /// Oldest first, for display.
  final List<ChatMessage> messages;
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
  }) => ConversationState(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    failure: failure,
    actionFailure: actionFailure,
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
    if (conversation == null) return;
    try {
      final newestFirst = await _repository.messages(_companyId, conversation.conversationId);
      if (isClosed) return;
      emit(state.copy(messages: newestFirst.reversed.toList(), loading: false));
      _markPartnerMessagesRead(conversation, newestFirst);
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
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

  Future<bool> send(String text) async {
    final conversation = state.conversation;
    final content = text.trim();
    if (conversation == null || content.isEmpty || state.sending) return false;
    emit(state.copy(sending: true));
    try {
      await _repository.sendMessage(_companyId, conversation.conversationId, content);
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

/// Invites only partner representatives the Backend has disclosed (connection history and their
/// messages). With none known the proposal cannot be sent (no representative directory API).
class MeetingProposalCubit extends Cubit<MeetingProposalState> {
  MeetingProposalCubit(this._repository, this._companyId, this._detail)
    : super(const MeetingProposalState());
  final NetworkingRepository _repository;
  final String _companyId;
  final ConnectionDetail _detail;

  Future<void> load() async {
    var messages = const <ChatMessage>[];
    try {
      final conversation = await _repository.conversation(
        _companyId,
        _detail.connection.connectionId,
      );
      if (conversation != null) {
        messages = await _repository.messages(_companyId, conversation.conversationId, size: 100);
      }
    } on AppFailure {
      // Candidates from the connection history are still usable.
    }
    if (isClosed) return;
    emit(
      MeetingProposalState(
        candidates: counterpartAccounts(_detail.connection, _companyId, _detail.history, messages),
        candidateNames: {
          for (final entry in _detail.history)
            if (entry.changedByAccountId != null && entry.changedByAccountName != null)
              entry.changedByAccountId!.toLowerCase(): entry.changedByAccountName!,
          for (final message in messages)
            if (!message.sentBy(_companyId) && message.senderName != null)
              message.senderAccountId.toLowerCase(): message.senderName!,
        },
        loading: false,
      ),
    );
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
}

// ── Outcomes ───────────────────────────────────────────────────────────────────────────

final class OutcomesState {
  const OutcomesState({
    this.outcomes = const [],
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final List<ConnectionOutcome> outcomes;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class OutcomesCubit extends Cubit<OutcomesState> {
  OutcomesCubit(this._repository, this._companyId, this._connectionId)
    : super(const OutcomesState());
  final NetworkingRepository _repository;
  final String _companyId;
  final String _connectionId;

  Future<void> load() async {
    emit(OutcomesState(outcomes: state.outcomes));
    try {
      final outcomes = await _repository.outcomes(_companyId, _connectionId);
      if (!isClosed) emit(OutcomesState(outcomes: outcomes, loading: false));
    } catch (error) {
      if (!isClosed) {
        emit(
          OutcomesState(outcomes: state.outcomes, loading: false, failure: communityFailure(error)),
        );
      }
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (state.busy) return false;
    emit(OutcomesState(outcomes: state.outcomes, loading: false, busy: true));
    try {
      await action();
      if (!isClosed) await load();
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(
          OutcomesState(
            outcomes: state.outcomes,
            loading: false,
            actionFailure: communityFailure(error),
          ),
        );
      }
      return false;
    }
  }

  Future<bool> report(String type, String summary) => _run(
    () => _repository.reportOutcome(
      _companyId,
      _connectionId,
      type,
      summary.trim().isEmpty ? null : summary.trim(),
    ),
  );

  /// DISPUTED requires a comment; validated here before calling the Backend.
  Future<bool> respond(String outcomeId, String status, String comment) {
    if (status == 'DISPUTED' && comment.trim().isEmpty) {
      emit(
        OutcomesState(
          outcomes: state.outcomes,
          loading: false,
          actionFailure: const AppFailure(
            FailureCategory.validation,
            code: 'OUTCOME_DISPUTE_COMMENT_REQUIRED',
          ),
        ),
      );
      return Future.value(false);
    }
    return _run(
      () => _repository.respondOutcome(
        _companyId,
        outcomeId,
        status,
        comment.trim().isEmpty ? null : comment.trim(),
      ),
    );
  }
}

// ── Business cards ─────────────────────────────────────────────────────────────────────

final class CardIssueState {
  const CardIssueState({this.issued, this.busy = false, this.failure});

  /// Held in memory for this screen only; the token is never readable again from the Backend.
  final IssuedCard? issued;
  final bool busy;
  final AppFailure? failure;
}

class CardIssueCubit extends Cubit<CardIssueState> {
  CardIssueCubit(this._repository, this._companyId) : super(const CardIssueState());
  final NetworkingRepository _repository;
  final String _companyId;

  Future<bool> issue(String displayName, String positionTitle) async {
    if (state.busy) return false;
    emit(const CardIssueState(busy: true));
    try {
      final issued = await _repository.issueCard(
        _companyId,
        displayName.trim(),
        positionTitle.trim().isEmpty ? null : positionTitle.trim(),
      );
      if (!isClosed) emit(CardIssueState(issued: issued));
      return true;
    } catch (error) {
      if (!isClosed) emit(CardIssueState(failure: communityFailure(error)));
      return false;
    }
  }

  void dismiss() => emit(const CardIssueState());
}

final class CardResolveState {
  const CardResolveState({this.preview, this.busy = false, this.failure, this.connection});
  final CardPreview? preview;
  final bool busy;
  final AppFailure? failure;
  final Connection? connection;
}

/// A card token received from another company (typed or pasted: the app has no camera scanner).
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
      final preview = await _repository.resolveCard(_token, _tenantId);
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
