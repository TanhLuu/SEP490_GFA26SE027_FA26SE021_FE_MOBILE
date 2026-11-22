import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/error/app_failure.dart';
import '../../../community/domain/community_repository.dart';
import '../../domain/today_plan.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'all_notices_event.dart';

/// One association whose notices are listed, with how far its pages are read.
final class NoticeSource {
  const NoticeSource({
    required this.tenantId,
    required this.name,
    this.loaded = 0,
    this.more = true,
  });
  final String tenantId, name;

  /// Pages read so far, and whether the server has more.
  final int loaded;
  final bool more;

  NoticeSource after(int page, bool more) =>
      NoticeSource(tenantId: tenantId, name: name, loaded: page, more: more);
}

/// Every association notice of the company on one page: newest first, filtered by association
/// or to the unread ones, and read further back page by page in each association.
final class AllNoticesState {
  const AllNoticesState({
    this.sources = const [],
    this.notices = const [],
    this.tenantId,
    this.unreadOnly = false,
    this.loading = false,
    this.failure,
  });

  final List<NoticeSource> sources;
  final List<TodayNotice> notices;

  /// The association filter; null for all of them.
  final String? tenantId;
  final bool unreadOnly;
  final bool loading;
  final AppFailure? failure;

  List<TodayNotice> get visible => [
    for (final notice in notices)
      if ((tenantId == null || notice.tenantId == tenantId) && (!unreadOnly || notice.unread))
        notice,
  ];

  Iterable<NoticeSource> get inView =>
      sources.where((s) => tenantId == null || s.tenantId == tenantId);

  bool get hasMore => inView.any((s) => s.more);

  AllNoticesState copy({
    List<NoticeSource>? sources,
    List<TodayNotice>? notices,
    String? Function()? tenantId,
    bool? unreadOnly,
    bool? loading,
    AppFailure? Function()? failure,
  }) => AllNoticesState(
    sources: sources ?? this.sources,
    notices: notices ?? this.notices,
    tenantId: tenantId == null ? this.tenantId : tenantId(),
    unreadOnly: unreadOnly ?? this.unreadOnly,
    loading: loading ?? this.loading,
    failure: failure == null ? this.failure : failure(),
  );
}

class AllNoticesBloc extends Bloc<AllNoticesEvent, AllNoticesState> {
  AllNoticesBloc(this._community, List<({String tenantId, String name})> associations)
    : super(
        AllNoticesState(
          sources: [for (final a in associations) NoticeSource(tenantId: a.tenantId, name: a.name)],
        ),
      ) {
    on<AllNoticesLoadRequested>((event, emit) => event.settle(() => _load(emit, reset: true)));
    on<AllNoticesMoreRequested>((event, emit) => event.settle(() => _load(emit, reset: false)));
    on<AllNoticesFilterChanged>((event, emit) => emit(state.copy(tenantId: () => event.tenantId)));
    on<AllNoticesUnreadToggled>((event, emit) => emit(state.copy(unreadOnly: !state.unreadOnly)));
    on<AllNoticesNoticeRead>(
      (event, emit) => emit(
        state.copy(
          notices: [for (final n in state.notices) n.noticeId == event.noticeId ? n.read() : n],
        ),
      ),
    );
  }

  final CommunityRepository _community;

  /// Page size of the community lists.
  static const pageSize = 20;

  /// [reset] reads the first page of every association; otherwise the next page of the ones in
  /// view that have more.
  Future<void> _load(Emitter<AllNoticesState> emit, {required bool reset}) async {
    if (state.loading) return;
    final sources = reset
        ? [for (final s in state.sources) NoticeSource(tenantId: s.tenantId, name: s.name)]
        : state.sources;
    final targets = reset
        ? sources
        : sources.where((s) => s.more && state.inView.contains(s)).toList();
    emit(state.copy(loading: true, failure: () => null));
    final pages = await Future.wait([for (final s in targets) _page(s)]);
    if (isClosed) return;
    final failed = pages.every((p) => p == null) && targets.isNotEmpty;
    final known = {for (final n in reset ? const <TodayNotice>[] : state.notices) n.noticeId: n};
    final next = [...sources];
    for (final (i, source) in targets.indexed) {
      final page = pages[i];
      if (page == null) continue;
      for (final n in page.items) {
        known[n.noticeId] = n;
      }
      next[next.indexOf(source)] = source.after(source.loaded + 1, page.more);
    }
    emit(
      state.copy(
        sources: next,
        notices: known.values.toList()..sort((a, b) => b.at.compareTo(a.at)),
        loading: false,
        failure: () => failed ? const AppFailure(FailureCategory.network) : null,
      ),
    );
  }

  Future<({List<TodayNotice> items, bool more})?> _page(NoticeSource source) async {
    try {
      final page = await _community.notices(source.tenantId, source.loaded + 1);
      return (
        items: [
          for (final notice in page.items)
            TodayNotice(
              noticeId: notice.noticeId,
              tenantId: source.tenantId,
              source: source.name,
              title: notice.title,
              important: notice.important,
              unread: notice.readAt == null,
              at: notice.deliveredAt.toLocal(),
            ),
        ],
        more: (source.loaded + 1) * pageSize < page.totalCount,
      );
    } catch (_) {
      return null;
    }
  }
}
