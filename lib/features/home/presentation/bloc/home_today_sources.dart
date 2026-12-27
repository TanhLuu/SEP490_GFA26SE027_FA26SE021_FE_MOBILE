import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart'
    show VerificationRepository, companyVerificationPath;
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import 'package:bizconnect_mobile/features/networking/networking_api.dart';
import 'package:bizconnect_mobile/features/payment/payment_api.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/date_format.dart';
import '../../../community/domain/community_repository.dart';
import '../../../community/domain/community_models.dart' show VotingPhase;
import '../../../event/domain/event_repository.dart';
import '../../../membership/domain/membership_repository.dart';
import '../../../networking/domain/networking_repository.dart';
import '../../domain/today_plan.dart';

/// The company's memberships with its unanswered invitations.
final class MembershipSnapshot {
  const MembershipSnapshot({this.memberships = const [], this.pendingInvitations = 0});

  static Future<MembershipSnapshot> load(MembershipRepository repository, String company) async {
    final results = await Future.wait([
      repository.entries(company, 1),
      repository.entries(company, 1, applications: true),
      repository.entries(company, 1, invitations: true),
    ]);
    return MembershipSnapshot(
      memberships: results[0].items,
      pendingInvitations: results[2].items.where((i) => i.invitation?.status == 'PENDING').length,
    );
  }

  final List<MembershipRecord> memberships;
  final int pendingInvitations;

  Iterable<MembershipRecord> get active => memberships.where((m) => m.status == 'ACTIVE');
}

/// Turns each source into timeline lines. A service that is down only removes its lines;
/// [incomplete] then tells the page not to claim that nothing is waiting.
final class TodaySources {
  TodaySources({required this.now, required this.companyId, this.names = const {}});

  final DateTime now;
  final String companyId;

  /// Association names by tenant id, for the tags of posts shown in several associations.
  final Map<String, String> names;

  /// Some lines, or some notices, could not be read.
  bool incomplete = false, noticesIncomplete = false;

  static const market = 'Thị trường';

  /// Terms ending within this many days and posts hidden within [postDays] become tasks.
  static const termDays = 7, postDays = 3;

  List<TodayItem> membershipTasks(MembershipSnapshot own) => [
    for (final member in own.memberships)
      if (member.status == 'PENDING_FEE')
        member.billingInvoiceId != null
            ? TodayItem(
                kind: TodayKind.fee,
                title: 'Đóng hội phí',
                detail: member.packageName.isEmpty ? 'Hóa đơn đã phát hành' : member.packageName,
                flag: 'chờ thanh toán',
                path: paymentsPath,
                tenantId: member.tenantId,
                source: member.tenantName,
              )
            : TodayItem(
                kind: TodayKind.plan,
                title: 'Chọn gói hội viên',
                detail: 'Đã được chấp nhận, chọn gói và thanh toán',
                path: membershipPackagesPath(member.membershipId),
                tenantId: member.tenantId,
                source: member.tenantName,
              )
      else if (member.status == 'SUSPENDED')
        TodayItem(
          kind: TodayKind.suspension,
          title: 'Tư cách hội viên đang tạm ngưng',
          detail: 'Xem lý do và liên hệ hiệp hội',
          path: membershipDetailPath(member.membershipId),
          tenantId: member.tenantId,
          source: member.tenantName,
        )
      else if (_termEnd(member) case final ends?)
        TodayItem(
          kind: TodayKind.term,
          title: 'Gia hạn hội viên',
          detail: 'Hết hạn ngày ${todayDate(ends)}',
          path: membershipPackagesPath(member.membershipId),
          tenantId: member.tenantId,
          source: member.tenantName,
        )
      else if (member.status == 'EXPIRED')
        TodayItem(
          kind: TodayKind.term,
          title: 'Gia hạn hội viên',
          detail: 'Gói đã hết hạn, gia hạn để tiếp tục',
          path: membershipPackagesPath(member.membershipId),
          tenantId: member.tenantId,
          source: member.tenantName,
        ),
    if (own.pendingInvitations > 0)
      TodayItem(
        kind: TodayKind.invitation,
        title: '${own.pendingInvitations} lời mời gia nhập chờ phản hồi',
        detail: 'Chấp nhận hoặc từ chối lời mời',
        path: invitationsPath,
        source: 'Gia nhập hiệp hội',
      ),
  ];

  /// The platform's request for company documents, waiting for the owner.
  Future<List<TodayItem>> documents(VerificationRepository repository) => _safe(
    () async => [
      for (final view in await repository.caseViews(companyId))
        if (view.asksOwner)
          TodayItem(
            kind: TodayKind.documents,
            title: 'Bổ sung giấy tờ doanh nghiệp',
            detail:
                '${view.overdue ? 'Đã quá hạn' : 'Hạn nộp'} ${formatDateTime(DateTime.tryParse(view.record.dueAt ?? '')) ?? ''}',
            path: companyVerificationPath,
            source: 'Quản trị nền tảng',
          ),
    ],
  );

  DateTime? _termEnd(MembershipRecord member) {
    if (member.status != 'ACTIVE') return null;
    final ends = DateTime.tryParse(member.currentTermEndsAt ?? '')?.toLocal();
    if (ends == null || ends.isBefore(now)) return null;
    return ends.difference(now).inDays < termDays ? ends : null;
  }

  /// The latest notices one association sent the company (first page, important ones pinned by
  /// the server).
  Future<List<TodayNotice>> notices(MembershipRecord member, CommunityRepository? community) async {
    if (community == null) return const [];
    try {
      return [
        for (final notice in (await community.notices(member.tenantId, 1)).items)
          TodayNotice(
            noticeId: notice.noticeId,
            tenantId: member.tenantId,
            source: member.tenantName,
            title: notice.title,
            important: notice.important,
            unread: notice.readAt == null,
            at: notice.deliveredAt.toLocal(),
          ),
      ];
    } catch (error) {
      if (_isFailure(error)) noticesIncomplete = true;
      return const [];
    }
  }

  /// Registered events and open votes and surveys of one association.
  Future<List<TodayItem>> association(
    MembershipRecord member, {
    EventRepository? events,
    CommunityRepository? community,
  }) async {
    final tenant = member.tenantId;
    final found = await Future.wait([
      _safe(
        () async => [
          // "registered" lists what is still ahead, soonest first.
          for (final event in (await events!.events(tenant, 1, view: 'registered')).items)
            if (event.status != 'CANCELLED')
              TodayItem(
                kind: TodayKind.event,
                at: event.startsAt.toLocal(),
                endsAt: event.endsAt?.toLocal(),
                title: event.title,
                detail: 'Sự kiện',
                source: member.tenantName,
                flag: event.status == 'CANCELLING'
                    ? 'đang hủy'
                    : (event.participation?.label ?? 'Đã đăng ký').toLowerCase(),
                path: communityEventPath(event.eventId),
                tenantId: tenant,
              ),
        ],
        skip: events == null,
      ),
      _safe(
        () async => [
          for (final vote in (await community!.votingSessions(tenant, 1)).items)
            TodayItem(
              kind: TodayKind.vote,
              at: vote.closesAt.toLocal(),
              title: 'Hạn bỏ phiếu: ${vote.title}',
              detail: 'Biểu quyết',
              source: member.tenantName,
              flag: vote.phaseAt(now) == VotingPhase.scheduled ? 'chưa mở' : 'chưa bỏ phiếu',
              waits: vote.phaseAt(now) == VotingPhase.open,
              path: communityBallotPath(vote.votingSessionId),
              tenantId: tenant,
            ),
        ],
        skip: community == null,
      ),
      _safe(
        () async => [
          for (final survey in (await community!.surveys(tenant, 1)).items)
            if (!survey.alreadySubmitted && survey.closesAt != null)
              TodayItem(
                kind: TodayKind.survey,
                at: survey.closesAt!.toLocal(),
                title: 'Hạn khảo sát: ${survey.title}',
                detail: 'Khảo sát',
                source: member.tenantName,
                flag: survey.status == 'SCHEDULED' ? 'chưa mở' : 'chưa trả lời',
                waits: survey.status != 'SCHEDULED',
                path: communitySurveyPath(survey.surveyId),
                tenantId: tenant,
              ),
        ],
        skip: community == null,
      ),
    ]);
    return found.expand((items) => items).toList();
  }

  /// Confirmed and proposed meetings, incoming connection requests and posts about to be hidden.
  Future<List<TodayItem>> networking(NetworkingRepository repository) async {
    // A meeting belongs to a connection, and the connection to the associations both companies
    // share: the meeting is shown under those associations.
    final connectionTenants = <String, List<String>>{};
    try {
      final page = await repository.connections(companyId, 1, status: 'CONNECTED');
      for (final connection in page.items) {
        connectionTenants[connection.connectionId] = connection.tenantIds;
      }
    } catch (_) {
      // The meetings are then tagged with the trade network only.
    }
    // Meetings come oldest first, so without a start the page of 20 would fill up with past ones.
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final found = await Future.wait([
      for (final status in const ['CONFIRMED', 'PROPOSED'])
        _safe(
          () async => [
            for (final meeting in (await repository.meetings(
              companyId,
              1,
              status: status,
              from: monday,
            )).items)
              if (meeting.startsAt case final at?)
                TodayItem(
                  kind: TodayKind.meeting,
                  at: at.toLocal(),
                  endsAt: meeting.endsAt?.toLocal(),
                  title: meeting.title,
                  detail: meeting.meetingType == 'ONLINE'
                      ? 'Lịch hẹn trực tuyến'
                      : (meeting.locationText ?? 'Lịch hẹn giao thương'),
                  flag: status == 'CONFIRMED'
                      ? null
                      : meeting.needsResponse
                      ? 'chờ bạn trả lời'
                      : 'chờ đối tác xác nhận',
                  waits: meeting.needsResponse,
                  source: _scopeSource(connectionTenants[meeting.connectionId] ?? const []),
                  sourceTenantId: connectionTenants[meeting.connectionId]?.firstOrNull,
                  path: networkingMeetingPath(meeting.meetingId),
                ),
          ],
        ),
      _safe(() async {
        final page = await repository.connections(
          companyId,
          1,
          status: 'PENDING',
          direction: 'INCOMING',
        );
        return [
          if (page.totalCount > 0)
            TodayItem(
              kind: TodayKind.connection,
              title: '${page.totalCount} yêu cầu kết nối mới',
              detail: 'Doanh nghiệp muốn kết nối với bạn',
              path: networkingConnectionsPath,
              source: market,
            ),
        ];
      }),
      _safe(
        () async => [
          for (final post in (await repository.myPosts(companyId, 1, status: 'ACTIVE')).items)
            if (post.expiresAt?.toLocal() case final ends?
                when ends.isAfter(now) && ends.difference(now).inDays < postDays)
              TodayItem(
                kind: TodayKind.post,
                title: 'Bài "${post.title}" sắp hết hạn',
                source: _scopeSource(post.associationScopeTenantIds),
                sourceTenantId: post.associationScopeTenantIds.firstOrNull,
                detail: _remaining(ends),
                path: '$networkingMyPostsPath/${Uri.encodeComponent(post.businessNeedId)}',
              ),
        ],
      ),
    ]);
    return found.expand((items) => items).toList();
  }

  /// The associations a post is shown in or a meeting is held under, e.g. "HH Hòa Bình" or "HH Hòa Bình +1".
  String _scopeSource(List<String> tenants) {
    final known = [for (final t in tenants) ?names[t.toLowerCase()]];
    if (known.isEmpty) return market;
    return known.length == 1 ? known.single : '${known.first} +${known.length - 1}';
  }

  String _remaining(DateTime ends) {
    final days = DateTime(
      ends.year,
      ends.month,
      ends.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    return days == 0
        ? 'Hết hạn hôm nay lúc ${todayTime(ends)}'
        : 'Hết hạn sau $days ngày, gia hạn để còn hiển thị';
  }

  Future<List<TodayItem>> _safe(
    Future<List<TodayItem>> Function() load, {
    bool skip = false,
  }) async {
    if (skip) return const [];
    try {
      return await load();
    } catch (error) {
      if (_isFailure(error)) incomplete = true;
      return const [];
    }
  }

  /// A source the company may not read (its package has no such benefit) has nothing to show;
  /// any other error means lines may be missing.
  static bool _isFailure(Object error) =>
      error is! AppFailure ||
      !const {
        FailureCategory.forbidden,
        FailureCategory.unauthorized,
        FailureCategory.notFound,
      }.contains(error.category);
}

String todayTime(DateTime at) =>
    '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

String todayDate(DateTime at) =>
    '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')}';
