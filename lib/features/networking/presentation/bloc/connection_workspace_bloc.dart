export '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';

part 'connection_workspace_event.dart';

enum ConnectionSection { messages, contacts, received, sent }

final class ConnectionWorkspaceState {
  const ConnectionWorkspaceState({this.lists = const {}, this.busy = const {}, this.failure});
  final Map<ConnectionSection, PagedState<Connection>> lists;
  final Set<String> busy;
  final AppFailure? failure;
  PagedState<Connection> list(ConnectionSection section) => lists[section] ?? const PagedState();
}

/// Filters and pagination are applied by the API, never to just the currently loaded page.
class ConnectionWorkspaceBloc extends Bloc<ConnectionWorkspaceEvent, ConnectionWorkspaceState> {
  ConnectionWorkspaceBloc(this.repository, this.companyId)
    : super(const ConnectionWorkspaceState()) {
    on<ConnectionWorkspaceRefreshRequested>(
      (event, emit) => event.settle(() => _onRefresh(event, emit)),
    );
    on<ConnectionWorkspaceSearchRequested>(_onSearch);
    on<ConnectionWorkspaceLoadRequested>(_onLoad);
    on<ConnectionWorkspaceTransitionRequested>(_onTransition);
  }
  final NetworkingRepository repository;
  final String companyId;
  final _versions = <ConnectionSection, int>{};
  final _loaded = <ConnectionSection, DateTime>{};
  String keyword = '';
  String? tenantId;

  void _put(
    Emitter<ConnectionWorkspaceState> emit,
    ConnectionSection section,
    PagedState<Connection> list,
  ) {
    if (!isClosed) {
      emit(
        ConnectionWorkspaceState(
          lists: {...state.lists, section: list},
          busy: state.busy,
          failure:
              state.failure?.category == FailureCategory.unauthorized ||
                  state.failure?.category == FailureCategory.forbidden
              ? null
              : state.failure,
        ),
      );
    }
  }

  Future<void> _onRefresh(
    ConnectionWorkspaceRefreshRequested event,
    Emitter<ConnectionWorkspaceState> emit,
  ) async {
    await Future.wait(
      (event.sections ??
              {
                ConnectionSection.messages,
                ConnectionSection.contacts,
                ConnectionSection.received,
                if (state.lists.containsKey(ConnectionSection.sent)) ConnectionSection.sent,
              })
          .map((section) => _onLoad(ConnectionWorkspaceLoadRequested(section), emit)),
    );
  }

  Future<void> _onSearch(
    ConnectionWorkspaceSearchRequested event,
    Emitter<ConnectionWorkspaceState> emit,
  ) async {
    final ConnectionWorkspaceSearchRequested(:value, :tenant) = event;
    keyword = value.trim();
    tenantId = tenant;
    await Future.wait([
      _onLoad(const ConnectionWorkspaceLoadRequested(ConnectionSection.messages), emit),
      _onLoad(const ConnectionWorkspaceLoadRequested(ConnectionSection.contacts), emit),
    ]);
  }

  Future<void> _onLoad(
    ConnectionWorkspaceLoadRequested event,
    Emitter<ConnectionWorkspaceState> emit,
  ) async {
    final ConnectionWorkspaceLoadRequested(:section, :more) = event;
    final old = state.list(section);
    if (more && (old.loading || !old.hasMore)) return;
    if (event.ifStale &&
        (old.loading ||
            old.page > 0 &&
                _loaded[section] != null &&
                DateTime.now().difference(_loaded[section]!) < const Duration(seconds: 45))) {
      return;
    }
    final version = (_versions[section] ?? 0) + 1;
    _versions[section] = version;
    final page = more ? old.page + 1 : 1;
    _put(
      emit,
      section,
      PagedState(items: old.items, page: old.page, total: old.total, loading: true),
    );
    try {
      final result = await repository.connections(
        companyId,
        page,
        status: section == ConnectionSection.contacts
            ? 'CONNECTED'
            : section == ConnectionSection.messages
            ? null
            : 'PENDING',
        direction: section == ConnectionSection.received
            ? 'INCOMING'
            : section == ConnectionSection.sent
            ? 'OUTGOING'
            : null,
        keyword: section == ConnectionSection.contacts || section == ConnectionSection.messages
            ? keyword
            : null,
        tenantId: section == ConnectionSection.contacts || section == ConnectionSection.messages
            ? tenantId
            : null,
        messaging: section == ConnectionSection.messages,
      );
      if (!isClosed && _versions[section] == version) {
        _loaded[section] = DateTime.now();
        _put(
          emit,
          section,
          PagedState(
            items: [if (more) ...old.items, ...result.items],
            page: result.page,
            total: result.totalCount,
          ),
        );
      }
    } catch (error) {
      if (!isClosed && _versions[section] == version) {
        final failure = communityFailure(error);
        final revoked =
            failure.category == FailureCategory.unauthorized ||
            failure.category == FailureCategory.forbidden;
        if (revoked) {
          _loaded.clear();
          for (final key in _versions.keys.toList()) {
            _versions[key] = _versions[key]! + 1;
          }
          emit(
            ConnectionWorkspaceState(
              lists: {section: PagedState(failure: failure)},
              busy: state.busy,
              failure: failure,
            ),
          );
          return;
        }
        _loaded.remove(section);
        _put(
          emit,
          section,
          PagedState(items: old.items, page: old.page, total: old.total, failure: failure),
        );
      }
    }
  }

  Future<void> _onTransition(
    ConnectionWorkspaceTransitionRequested event,
    Emitter<ConnectionWorkspaceState> emit,
  ) {
    final ConnectionWorkspaceTransitionRequested(:connection, :command) = event;
    return event.settle(() async {
      if (state.busy.contains(connection.connectionId)) return false;
      emit(
        ConnectionWorkspaceState(
          lists: state.lists,
          busy: {...state.busy, connection.connectionId},
        ),
      );
      AppFailure? failure;
      try {
        await repository.transition(companyId, connection, command);
      } catch (error) {
        failure = communityFailure(error);
      }
      if (isClosed) return false;
      emit(
        ConnectionWorkspaceState(
          lists: state.lists,
          busy: {...state.busy}..remove(connection.connectionId),
          failure: failure,
        ),
      );
      // A conflicting action also refreshes: another session may already have answered the invitation.
      await _onRefresh(ConnectionWorkspaceRefreshRequested(), emit);
      return failure == null;
    });
  }
}
