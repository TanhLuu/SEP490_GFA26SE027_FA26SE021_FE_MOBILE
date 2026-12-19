import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/bloc/paged_bloc.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_page.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/participation_pages.dart';

void main() {
  testWidgets('a denied request from a hidden filter invalidates the visible cached list safely', (
    tester,
  ) async {
    final old = Completer<CommunityPage<int>>();
    var denied = false;
    Future<void> show(String view) => tester.pumpWidget(
      MaterialApp(
        home: ParticipationPages<int>(
          view: view,
          fetch: (filter, page) {
            if (filter == 'a') return old.future;
            if (denied) throw const AppFailure(FailureCategory.forbidden);
            return Future.value(const CommunityPage([99], 1, 1, 20));
          },
          builder: (context, invalidate) => BlocBuilder<PagedBloc<int>, PagedState<int>>(
            builder: (_, state) => Text('rows:${state.items.join(',')}'),
          ),
        ),
      ),
    );
    await show('a');
    await tester.pump();
    await show('b');
    await tester.pump();
    await tester.pump();
    expect(find.text('rows:99'), findsOneWidget);
    denied = true;
    old.completeError(const AppFailure(FailureCategory.forbidden));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    expect(find.text('rows:99'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visited filters retain their page until TTL or explicit invalidation, with independent scope',
    (tester) async {
      final calls = <String>[];
      var now = DateTime.utc(2026, 11, 19);
      Future<void> show(String view, {String scope = 'account/company/tenant'}) =>
          tester.pumpWidget(
            MaterialApp(
              home: ParticipationPages<int>(
                key: ValueKey(scope),
                view: view,
                clock: () => now,
                fetch: (filter, page) async {
                  calls.add('$scope/$filter/$page');
                  return CommunityPage([page], 3, page, 1);
                },
                builder: (context, invalidate) => Column(
                  children: [
                    TextButton(onPressed: invalidate, child: const Text('invalidate')),
                    TextButton(
                      onPressed: () =>
                          context.read<PagedBloc<int>>().add(const NextPageRequested()),
                      child: const Text('next'),
                    ),
                    BlocBuilder<PagedBloc<int>, PagedState<int>>(
                      builder: (_, state) => Text('rows:${state.items.join(',')}'),
                    ),
                  ],
                ),
              ),
            ),
          );
      await show('a');
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('next'));
      await tester.pump();
      await tester.pump();
      await show('b');
      await tester.pump();
      await tester.pump();
      await show('a');
      await tester.pump();
      expect(calls.length, 3);
      expect(find.text('rows:1,2'), findsOneWidget);
      now = now.add(const Duration(seconds: 46));
      await show('b');
      await tester.pump();
      await tester.pump();
      expect(calls.length, 4);
      await tester.tap(find.text('invalidate'));
      await tester.pump();
      await tester.pump();
      expect(calls.length, 5);
      await show('b', scope: 'other-account/company/tenant');
      await tester.pump();
      await tester.pump();
      expect(calls.length, 6);
    },
  );

  testWidgets('refreshes a visible empty view until a later item appears', (tester) async {
    var calls = 0;
    var items = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticipationPages<int>(
          view: 'pending',
          refreshEmptyViews: const {'pending'},
          fetch: (_, _) async {
            calls++;
            return CommunityPage([...items], items.length, 1, 20);
          },
          builder: (_, _) => BlocBuilder<PagedBloc<int>, PagedState<int>>(
            builder: (_, state) => Text('rows:${state.items.join(',')}'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
    expect(find.text('rows:'), findsOneWidget);

    items = [7];
    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('rows:7'), findsOneWidget);
  });

  testWidgets('continues empty retries at a capped interval while visible', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ParticipationPages<int>(
          view: 'pending',
          refreshEmptyViews: const {'pending'},
          fetch: (_, _) async {
            calls++;
            return const CommunityPage<int>([], 0, 1, 20);
          },
          builder: (_, _) => BlocBuilder<PagedBloc<int>, PagedState<int>>(
            builder: (_, state) => Text('empty:${state.isEmpty}'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(calls, 4);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    await tester.pump();
    expect(calls, 5);
  });
}
