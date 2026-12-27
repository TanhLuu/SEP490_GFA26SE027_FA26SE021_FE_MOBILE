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
  bool live = false;
  @override
  Future<void> cancel() async {
    cancellations++;
  }
}

class _Notifications implements NotificationRepository {
  int watches = 0, reads = 0;
  final subscription = _Subscription();
  late void Function(bool live) onLive;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<int> unreadCount() async {
    reads++;
    return 2;
  }

  @override
  RealtimeSubscription? watchCreated(
    void Function() onChanged, {
    required void Function(bool live) onLive,
  }) {
    watches++;
    this.onLive = onLive;
    return subscription;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'bells share one watcher/timer; the timer runs only while realtime is down; disposal cancels it',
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
      repository.onLive(true);
      await tester.pump(const Duration(seconds: 61));
      expect(repository.reads, 4);
      repository.onLive(false);
      await tester.pump(const Duration(seconds: 61));
      expect(repository.reads, 5);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 61));
      expect(repository.reads, 5);
      expect(repository.subscription.cancellations, 1);
    },
  );
}
