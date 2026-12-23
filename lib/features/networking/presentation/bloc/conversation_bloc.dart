export '../../../../core/bloc/bloc_reply.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/realtime_hub.dart';
import '../../../../core/network/request_id.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

part 'conversation_event.dart';
part 'conversation_state.dart';

class ConversationBloc extends Bloc<ConversationEvent, ConversationState> {
  ConversationBloc(
    this._repository,
    this._companyId,
    this._connectionId, {
    this.pollInterval = const Duration(seconds: 10),
  }) : super(const ConversationState()) {
    on<ConversationLoadRequested>(_onLoad);
    on<ConversationOpenRequested>(_onOpen);
    on<ConversationStartCheckRequested>(_onStartCheck);
    on<ConversationRefreshMessagesRequested>(_onRefreshMessages);
    on<ConversationLoadOlderRequested>(
      (event, emit) => event.settle(() => _onLoadOlder(event, emit)),
    );
    on<ConversationClearHistoryRequested>(_onClearHistory);
    on<ConversationSendRequested>(_onSend);
  }
  final NetworkingRepository _repository;
  final String _companyId;
  final String _connectionId;
  final Duration pollInterval;
  final _acknowledged = <String>{};
  String? _clearRequestId;
  int _historyVersion = 0;
  int _nextPage = 2;
  bool _refreshing = false;

  /// A refresh was asked for while the messages were being read; that answer may miss the newest one.
  bool _refreshAgain = false;
  bool _checkingStart = false;
  Timer? _timer;
  RealtimeSubscription? _realtime;
  StreamSubscription<bool>? _connection;

  Future<void> _onLoad(ConversationLoadRequested event, Emitter<ConversationState> emit) async {
    emit(state.copy(loading: true));
    try {
      final conversation = await _repository.conversation(_companyId, _connectionId);
      if (isClosed) return;
      if (conversation == null) {
        emit(const ConversationState(loading: false));
        // The partner may start it while this screen is open.
        _poll(true);
        return;
      }
      emit(state.copy(conversation: conversation));
      await _onRefreshMessages(const ConversationRefreshMessagesRequested(), emit);
      _startPolling();
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    }
  }

  Future<void> _onOpen(ConversationOpenRequested event, Emitter<ConversationState> emit) async {
    if (state.sending) return;
    emit(state.copy(sending: true, loading: false));
    try {
      final conversation = await _repository.openConversation(_companyId, _connectionId);
      if (isClosed) return;
      emit(ConversationState(conversation: conversation, loading: false));
      // The partner may have opened it first and already written.
      await _onRefreshMessages(const ConversationRefreshMessagesRequested(), emit);
      _startPolling();
    } catch (error) {
      if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
    }
  }

  Future<void> _onStartCheck(
    ConversationStartCheckRequested event,
    Emitter<ConversationState> emit,
  ) async {
    if (state.conversation != null || state.sending || _checkingStart) return;
    _checkingStart = true;
    try {
      final conversation = await _repository.conversation(_companyId, _connectionId);
      if (isClosed || conversation == null || state.conversation != null || state.sending) return;
      emit(state.copy(conversation: conversation));
      await _onRefreshMessages(const ConversationRefreshMessagesRequested(), emit);
      _startPolling();
    } catch (_) {
      // Checked again at the next tick.
    } finally {
      _checkingStart = false;
    }
  }

  /// Reads once more when something arrived during the read that has just ended.
  void _catchUp() {
    if (!_refreshAgain || isClosed) return;
    _refreshAgain = false;
    add(const ConversationRefreshMessagesRequested());
  }

  Future<void> _onRefreshMessages(
    ConversationRefreshMessagesRequested event,
    Emitter<ConversationState> emit,
  ) async {
    final conversation = state.conversation;
    if (conversation == null) return;
    if (_refreshing || state.loadingOlder) {
      _refreshAgain = true;
      return;
    }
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
      _catchUp();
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

  Future<void> _onLoadOlder(
    ConversationLoadOlderRequested event,
    Emitter<ConversationState> emit,
  ) async {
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
    } finally {
      _catchUp();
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

  Future<void> _onClearHistory(
    ConversationClearHistoryRequested event,
    Emitter<ConversationState> emit,
  ) => event.settle(() async {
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
      await _onRefreshMessages(const ConversationRefreshMessagesRequested(), emit);
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
      return false;
    }
  });

  Future<void> _onSend(ConversationSendRequested event, Emitter<ConversationState> emit) {
    final ConversationSendRequested(:text, :files) = event;
    return event.settle(() async {
      final conversation = state.conversation;
      final content = text.trim();
      if (conversation == null || (content.isEmpty && files.isEmpty) || state.sending) return false;
      emit(state.copy(sending: true));
      try {
        if (files.isEmpty) {
          await _repository.sendMessage(_companyId, conversation.conversationId, content);
        } else {
          await _repository.sendMessageFiles(
            _companyId,
            conversation.conversationId,
            content,
            files,
          );
        }
        if (isClosed) return true;
        emit(state.copy(sending: false));
        await _onRefreshMessages(const ConversationRefreshMessagesRequested(), emit);
        return true;
      } catch (error) {
        if (!isClosed) emit(state.copy(sending: false, actionFailure: communityFailure(error)));
        return false;
      }
    });
  }

  /// Prefers the realtime hub; polls over HTTP only when it is unavailable or disconnected.
  void _startPolling() {
    final conversation = state.conversation;
    if (conversation == null) return;
    _poll(true);
    if (_realtime != null) return;
    _repository
        .watchConversation(
          conversation.conversationId,
          () => add(const ConversationRefreshMessagesRequested()),
        )
        .then((subscription) {
          if (subscription == null) return;
          if (isClosed) {
            subscription.cancel();
            return;
          }
          _realtime = subscription;
          _poll(false);
          // A message sent before the subscription was ready raised no event here.
          add(const ConversationRefreshMessagesRequested());
          _connection = _repository.realtimeConnection?.listen((connected) {
            if (isClosed) return;
            _poll(!connected);
            // Catch up on anything sent while the hub was reconnecting.
            if (connected) add(const ConversationRefreshMessagesRequested());
          });
        });
  }

  void _poll(bool enabled) {
    _timer?.cancel();
    _timer = enabled
        ? Timer.periodic(
            pollInterval,
            (_) => add(
              state.conversation == null
                  ? const ConversationStartCheckRequested()
                  : const ConversationRefreshMessagesRequested(),
            ),
          )
        : null;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _connection?.cancel();
    _realtime?.cancel();
    return super.close();
  }
}
