import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/home/presentation/bloc/all_notices_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Association "a" has 25 notices (two pages), "b" has 3; even ones are read.
class _Community implements CommunityRepository {
  final pages = <String>[];

  @override
  Future<CommunityPage<MemberNotice>> notices(String tenant, int page) async {
    pages.add('$tenant:$page');
    final total = tenant == 'a' ? 25 : 3;
    final start = (page - 1) * 20;
    return CommunityPage(
      [
        for (var i = start; i < total && i < start + 20; i++)
          MemberNotice(
            noticeId: '$tenant$i',
            tenantId: tenant,
            title: 'Thông báo $tenant$i',
            body: '',
            important: false,
            deliveredAt: DateTime.utc(2026, 11, 14).subtract(Duration(hours: i)),
            readAt: i.isEven ? DateTime.utc(2026, 11, 14) : null,
          ),
      ],
      total,
      page,
      20,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('All associations are listed newest first, each read further back on demand', () async {
    final community = _Community();
    final bloc = AllNoticesBloc(community, [
      (tenantId: 'a', name: 'HH A'),
      (tenantId: 'b', name: 'HH B'),
    ]);
    addTearDown(bloc.close);

    await bloc.ask(AllNoticesLoadRequested());
    expect(bloc.state.notices, hasLength(23));
    expect(bloc.state.notices.first.at.isAfter(bloc.state.notices.last.at), isTrue);
    expect(bloc.state.notices.where((n) => n.tenantId == 'b').first.source, 'HH B');
    expect(bloc.state.hasMore, isTrue);

    // Only "b" in view: nothing more to read there.
    bloc.add(const AllNoticesFilterChanged('b'));
    await pumpEventQueue();
    expect(bloc.state.visible, hasLength(3));
    expect(bloc.state.hasMore, isFalse);

    bloc.add(const AllNoticesFilterChanged(null));
    await bloc.ask(AllNoticesMoreRequested());
    expect(community.pages, ['a:1', 'b:1', 'a:2']);
    expect(bloc.state.notices, hasLength(28));
    expect(bloc.state.hasMore, isFalse);

    bloc.add(const AllNoticesUnreadToggled());
    await pumpEventQueue();
    final unread = bloc.state.visible.length;
    expect(bloc.state.visible.every((n) => n.unread), isTrue);

    bloc.add(AllNoticesNoticeRead(bloc.state.visible.first.noticeId));
    await pumpEventQueue();
    expect(bloc.state.visible, hasLength(unread - 1));
  });
}
