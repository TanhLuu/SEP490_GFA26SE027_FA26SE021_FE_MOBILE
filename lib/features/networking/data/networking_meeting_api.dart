part of 'networking_repository.dart';

mixin NetworkingMeetingApi on NetworkingTransport {
  Future<CommunityPage<Meeting>> meetings(String companyId, int page, {String? status}) => _page(
    '${networkingRepositoryCompany(companyId)}/meetings',
    page,
    (row) => Meeting.fromJson(row),
    query: {'status': ?status},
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
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    required List<({String companyId, String accountId})> invited,
    String? tenantId,
    String? description,
    String? meetingUrl,
    String? locationText,
  }) async {
    final row = jsonObject(
      await _post(
        '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}/meetings',
        {
          'tenantId': tenantId,
          'title': title,
          'description': description,
          'meetingType': meetingType,
          'meetingUrl': meetingType == 'ONLINE' ? meetingUrl : null,
          'locationText': meetingType == 'OFFLINE' ? locationText : null,
          'startsAt': startsAt.toUtc().toIso8601String(),
          'endsAt': endsAt.toUtc().toIso8601String(),
          'invitedParticipants': [
            for (final p in invited) {'companyId': p.companyId, 'accountId': p.accountId},
          ],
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

  Future<void> respondMeeting(String companyId, String meetingId, bool accept) => _post(
    '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meetingId)}/${accept ? 'accept' : 'decline'}',
  );

  Future<void> endMeeting(String companyId, Meeting meeting, String command) => _post(
    '${networkingRepositoryCompany(companyId)}/meetings/${networkingRepositoryId(meeting.meetingId)}/$command',
    {'expectedVersion': meeting.version},
  );
}
