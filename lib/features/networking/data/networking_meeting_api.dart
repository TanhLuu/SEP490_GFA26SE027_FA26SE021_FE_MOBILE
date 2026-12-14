part of 'networking_repository.dart';

mixin NetworkingMeetingApi on NetworkingTransport {
  Future<CommunityPage<Meeting>> meetings(
    String companyId,
    int page, {
    String? status,
    String? view,
    DateTime? from,
    DateTime? to,
  }) => _page(
    '${networkingRepositoryCompany(companyId)}/meetings',
    page,
    (row) => Meeting.fromJson(row),
    query: {
      'status': ?status,
      'view': ?view,
      'from': ?from?.toUtc().toIso8601String(),
      'to': ?to?.toUtc().toIso8601String(),
    },
  );

  Future<Meeting> meeting(String companyId, String meetingId) async => Meeting.detailFromJson(
    await api.get(
      '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meetingId)}',
      authenticated: true,
    ),
  );

  Future<String> createMeeting(
    String companyId,
    String connectionId, {
    required String clientRequestId,
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    String? tenantId,
    String? description,
    String? meetingUrl,
    String? locationText,
  }) async {
    final row = jsonObject(
      await _post(
        '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}/meetings',
        {
          'clientRequestId': clientRequestId,
          'tenantId': tenantId,
          'title': title,
          'description': description,
          'meetingType': meetingType,
          'meetingUrl': meetingType == 'ONLINE' ? meetingUrl : null,
          'locationText': meetingType == 'OFFLINE' ? locationText : null,
          'startsAt': startsAt.toUtc().toIso8601String(),
          'endsAt': endsAt.toUtc().toIso8601String(),
        },
      ),
    );
    return textOf(row, 'meetingId');
  }

  /// Timeline of a meeting (created, rescheduled, confirmed…), newest first.
  Future<List<MeetingHistoryEntry>> meetingHistory(
    String companyId,
    String meetingId,
  ) async => jsonRows(
    jsonObject(
      await api.get(
        '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meetingId)}/history',
        query: {'page': 1, 'pageSize': 50},
        authenticated: true,
      ),
    )['items'],
  ).map(meetingHistoryEntryFromJson).toList();

  /// Either side proposes a new time; the proposer accepts and the other side confirms again.
  Future<void> rescheduleMeeting(
    String companyId,
    Meeting meeting,
    DateTime startsAt,
    DateTime endsAt,
  ) => _post(
    '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meeting.meetingId)}/reschedule',
    {
      'expectedVersion': meeting.version,
      'startsAt': startsAt.toUtc().toIso8601String(),
      'endsAt': endsAt.toUtc().toIso8601String(),
    },
  );

  Future<CommunityPage<Introduction>> introductions(String companyId, int page, {String? status}) =>
      _page(
        '${networkingRepositoryCompany(companyId)}/introductions',
        page,
        introductionFromJson,
        query: {'status': status == null || status.isEmpty ? null : status},
      );

  /// Introduces [fromCompanyId] to [toCompanyId] within one association.
  Future<void> sendIntroduction(
    String companyId, {
    required String tenantId,
    required String fromCompanyId,
    required String toCompanyId,
    String? message,
  }) => _post('${networkingRepositoryCompany(companyId)}/introductions', {
    'tenantId': tenantId,
    'fromCompanyId': fromCompanyId,
    'toCompanyId': toCompanyId,
    'message': message,
  });

  Future<void> respondIntroduction(String companyId, String introductionId, bool accept) => _post(
    '${networkingRepositoryCompany(companyId)}/introductions/${networkingRepositoryId(introductionId)}/${accept ? 'accept' : 'decline'}',
  );

  Future<void> acceptMeeting(String companyId, String meetingId, int expectedVersion) => _post(
    '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meetingId)}/accept',
    {'expectedVersion': expectedVersion},
  );

  Future<void> endMeeting(String companyId, Meeting meeting, String command) => _post(
    '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meeting.meetingId)}/$command',
    {'expectedVersion': meeting.version},
  );
}
