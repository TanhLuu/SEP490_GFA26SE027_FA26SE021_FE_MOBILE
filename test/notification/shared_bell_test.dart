import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/realtime_subscription.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_repository.dart';
import 'package:bizconnect_mobile/features/notification/notification_api.dart';

class _Subscription implements RealtimeSubscription {
  int cancellations = 0;
  @override
  Future<void> cancel() async {
    cancellations++;
  }
}

class _Notifications implements NotificationRepository {
  int watches = 0, reads = 0;
  final connection = Completer<RealtimeSubscription?>();
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Stream<bool>? get realtimeConnection => null;
  @override
  Future<int> unreadCount() async {
    reads++;
    return 2;
  }

  @override
  Future<RealtimeSubscription?> watchCreated(void Function() onCreated) {
    watches++;
    return connection.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'bells share one watcher/timer; a late realtime connection is cancelled after disposal',
    (tester) async {
      final repository = _Notifications();
      late UnreadNotificationsBloc bloc;
      await tester.pumpWidget(
        RepositoryProvider<NotificationRepository>.value(
          value: repository,
          child: BlocProvider(
            create: (_) =>
                bloc = UnreadNotificationsBloc(repository)
                  ..add(const UnreadNotificationsStartRequested()),
            child: const MaterialApp(
              home: Scaffold(
                body: Row(children: [NotificationBellButton(), NotificationBellButton()]),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(repository.watches, 1);
      expect(repository.reads, 1);
      bloc.add(const UnreadNotificationsStartRequested());
      await tester.pump();
      expect(repository.watches, 1);
      await tester.pump(const Duration(seconds: 61));
      expect(repository.reads, 3);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final subscription = _Subscription();
      repository.connection.complete(subscription);
      await tester.pump();
      expect(subscription.cancellations, 1);
    },
  );
}
