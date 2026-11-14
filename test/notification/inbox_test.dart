import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_repository.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/bloc/notification_cubits.dart';

InAppNotification item(String id) => InAppNotification(
  id: id,
  topicCode: 'SUPPORT',
  title: 'Yêu cầu hỗ trợ',
  body: 'Đã cập nhật',
  createdAt: DateTime.utc(2026, 10, 29),
);

class FakeNotifications implements NotificationRepository {
  bool fail = false;
  int readCalls = 0;
  @override
  Future<InAppNotificationPage> list(
    int page, {
    bool unreadOnly = false,
    int pageSize = 20,
  }) async => InAppNotificationPage(
    items: page == 1 ? [item('a')] : [item('a'), item('b')],
    page: page,
    pageSize: 1,
    total: 2,
    unreadCount: 2,
  );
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
  late NotificationInboxCubit cubit;
  setUp(() {
    repository = FakeNotifications();
    cubit = NotificationInboxCubit(repository, clock: () => DateTime.utc(2026, 10, 29));
  });
  tearDown(() => cubit.close());
  test('MOB-NOTIFY-001 [N] load more removes duplicate notifications across pages', () async {
    await cubit.refresh();
    await cubit.loadMore();
    expect(cubit.state.items.map((n) => n.id), ['a', 'b']);
  });
  test('MOB-NOTIFY-002 [N] successful read updates badge only once', () async {
    await cubit.refresh();
    expect(await cubit.markRead(cubit.state.items.single), isTrue);
    expect(cubit.state.unreadCount, 1);
    await cubit.markRead(cubit.state.items.single);
    expect(repository.readCalls, 1);
  });
  test('MOB-NOTIFY-003 [A] failed read retains unread state', () async {
    await cubit.refresh();
    repository.fail = true;
    expect(await cubit.markRead(cubit.state.items.single), isFalse);
    expect(cubit.state.items.single.unread, isTrue);
    expect(cubit.state.unreadCount, 2);
    expect(cubit.state.actionFailure, isNotNull);
  });
  test('MOB-NOTIFY-004 [N] mark all read clears badge and read indicators', () async {
    await cubit.refresh();
    await cubit.markAllRead();
    expect(cubit.state.unreadCount, 0);
    expect(cubit.state.items.every((n) => !n.unread), isTrue);
  });
}
