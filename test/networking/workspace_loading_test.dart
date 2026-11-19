import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/connection_workspace_bloc.dart';

class _Repository implements NetworkingRepository {
  AppFailure? failure;
  final calls = <String>[];
  @override
  Future<CommunityPage<Connection>> connections(
    String company,
    int page, {
    String? status,
    String? direction,
    String? keyword,
    String? tenantId,
    bool messaging = false,
  }) async {
    calls.add(direction ?? (messaging ? 'messages' : 'contacts'));
    if (failure != null) throw failure!;
    return const CommunityPage([], 0, 1, 20);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'initial load defers sent invitations; visited sections reuse state and targeted return refreshes only partners',
    () async {
      final repository = _Repository();
      final bloc = ConnectionWorkspaceBloc(repository, 'company');
      await bloc.ask(ConnectionWorkspaceRefreshRequested());
      expect(repository.calls, ['messages', 'contacts', 'INCOMING']);
      bloc.add(const ConnectionWorkspaceLoadRequested(ConnectionSection.sent, ifStale: true));
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls.last, 'OUTGOING');
      bloc.add(const ConnectionWorkspaceLoadRequested(ConnectionSection.sent, ifStale: true));
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls.length, 4);
      await bloc.ask(
        ConnectionWorkspaceRefreshRequested(
          sections: {ConnectionSection.messages, ConnectionSection.contacts},
        ),
      );
      expect(repository.calls.length, 6);
      repository.failure = const AppFailure(FailureCategory.forbidden);
      await bloc.ask(ConnectionWorkspaceRefreshRequested(sections: {ConnectionSection.sent}));
      expect(bloc.state.lists.length, 1);
      expect(bloc.state.list(ConnectionSection.sent).failure?.category, FailureCategory.forbidden);
      await bloc.close();
    },
  );
}
