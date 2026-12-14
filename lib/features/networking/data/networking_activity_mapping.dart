import '../../../core/network/json_readers.dart';
import '../domain/introduction.dart';
import '../domain/meeting_history_entry.dart';

Introduction introductionFromJson(Json row) => Introduction(
  introductionId: textOf(row, 'introductionId'),
  fromCompanyId: textOf(row, 'fromCompanyId'),
  toCompanyId: textOf(row, 'toCompanyId'),
  status: textOf(row, 'status'),
  introducerId: textOf(row, 'introducerId'),
  introducerType: textOf(row, 'introducerType'),
  fromCompanyName: row['fromCompanyName'] is String ? row['fromCompanyName'] as String : null,
  toCompanyName: row['toCompanyName'] is String ? row['toCompanyName'] as String : null,
  message: textOf(row, 'message'),
  createdAt: DateTime.tryParse(textOf(row, 'createdAt')),
);

MeetingHistoryEntry meetingHistoryEntryFromJson(Json row) => MeetingHistoryEntry(
  details: textOf(row, 'details'),
  eventType: textOf(row, 'eventType'),
  occurredAt: DateTime.tryParse(textOf(row, 'occurredAt')),
  changedByAccountId: textOf(row, 'changedByAccountId').isEmpty
      ? null
      : textOf(row, 'changedByAccountId'),
);
