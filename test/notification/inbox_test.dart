import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_repository.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/bloc/notification_blocs.dart';

InAppNotification item(String id) => InAppNotification(
  id: id,
  topicCode: 'SUPPORT',
  title: 'Yêu cầu hỗ trợ',
  body: 'Đã cập nhật',
  createdAt: DateTime.utc(2026, 10, 29),
);

class FakeNotifications implements NotificationRepository {
  bool fail = false;
  bool deleted = false;
  DateTime? deleteBefore;
  Completer<InAppNotificationPage>? pending;
  int readCalls = 0;
  @override
  Future<InAppNotificationPage> list(int page, {bool unreadOnly = false, int pageSize = 20}) async {
    if (pending case final request?) {
      pending = null;
      return request.future;
    }
    return InAppNotificationPage(
      items: deleted
          ? [item('new')]
          : page == 1
          ? [item('a')]
          : [item('a'), item('b')],
      page: page,
      pageSize: 1,
      total: 2,
      unreadCount: 2,
    );
  }

  @override
  Future<void> deleteAll(DateTime before) async {
    if (fail) throw const AppFailure(FailureCategory.network);
    deleteBefore = before;
    deleted = true;
  }

  @override
  Future<void> markRead(String notificationId) async {
    readCalls++;
    if (fail) throw const AppFailure(FailureCategory.network);
  }

  @override
  Future<void> markAllRead() async {
    if (fail) throw const AppFailure(FailureCategory.network);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeNotifications repository;
  late NotificationInboxBloc bloc;
  setUp(() {
    repository = FakeNotifications();
    bloc = NotificationInboxBloc(repository, clock: () => DateTime.utc(2026, 10, 29));
  });
  tearDown(() => bloc.close());
  test('MOB-NOTIFY-001 [N] load more removes duplicate notifications across pages', () async {
    bloc.add(NotificationInboxRefreshRequested());
    await pumpEventQueue();
    bloc.add(const NotificationInboxLoadMoreRequested());
    await pumpEventQueue();
    expect(bloc.state.items.map((n) => n.id), ['a', 'b']);
  });
  test('MOB-NOTIFY-002 [N] successful read updates badge only once', () async {
    bloc.add(NotificationInboxRefreshRequested());
    await pumpEventQueue();
    expect(await bloc.ask(NotificationInboxMarkReadRequested(bloc.state.items.single)), isTrue);
    expect(bloc.state.unreadCount, 1);
    await bloc.ask(NotificationInboxMarkReadRequested(bloc.state.items.single));
    expect(repository.readCalls, 1);
  });
  test('MOB-NOTIFY-003 [A] failed read retains unread state', () async {
    bloc.add(NotificationInboxRefreshRequested());
    await pumpEventQueue();
    repository.fail = true;
    expect(await bloc.ask(NotificationInboxMarkReadRequested(bloc.state.items.single)), isFalse);
    expect(bloc.state.items.single.unread, isTrue);
    expect(bloc.state.unreadCount, 2);
    expect(bloc.state.actionFailure, isNotNull);
  });
  test('MOB-NOTIFY-004 [N] mark all read clears badge and read indicators', () async {
    bloc.add(NotificationInboxRefreshRequested());
    await pumpEventQueue();
    bloc.add(const NotificationInboxMarkAllReadRequested());
    await pumpEventQueue();
    expect(bloc.state.unreadCount, 0);
    expect(bloc.state.items.every((n) => !n.unread), isTrue);
  });
  test('clear uses the captured server cutoff and rejects an older refresh result', () async {
    await bloc.ask(NotificationInboxRefreshRequested());
    final old = Completer<InAppNotificationPage>();
    repository.pending = old;
    final refresh = bloc.ask(NotificationInboxRefreshRequested());
    await pumpEventQueue();
    final before = DateTime.utc(2026, 12, 8);
    expect(await bloc.ask(NotificationInboxDeleteAllRequested(before)), isTrue);
    old.complete(
      InAppNotificationPage(
        items: [item('stale')],
        page: 1,
        pageSize: 20,
        total: 1,
        unreadCount: 1,
      ),
    );
    await refresh;
    expect(repository.deleteBefore, before);
    expect(bloc.state.items.single.id, 'new');
  });
  test('failed clear preserves the inbox and exposes the error', () async {
    await bloc.ask(NotificationInboxRefreshRequested());
    repository.fail = true;
    expect(await bloc.ask(NotificationInboxDeleteAllRequested(DateTime.utc(2026, 12, 8))), isFalse);
    expect(bloc.state.items.single.id, 'a');
    expect(bloc.state.actionFailure, isNotNull);
  });
}
