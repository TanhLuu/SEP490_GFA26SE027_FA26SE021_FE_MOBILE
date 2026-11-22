import '../../../core/network/json_readers.dart';
import '../../company/data/company_profile_mapping.dart';
import '../../company/data/registration_mapping.dart';
import '../domain/membership_record.dart';
import '../domain/membership_application_view.dart';

MembershipRecord membershipRecordFromJson(Json row) => MembershipRecord(
  membershipId: textOf(row, 'membershipId'),
  applicationId: textOf(row, 'applicationId'),
  invitationId: textOf(row, 'invitationId'),
  companyId: textOf(row, 'companyId'),
  companyName: textOf(row, 'companyName'),
  tenantId: textOf(row, 'tenantId'),
  tenantName: textOf(row, 'tenantName'),
  status: textOf(row, 'status'),
  effectiveStatus: textOf(row, 'effectiveStatus'),
  packageName: textOf(row, 'packageName'),
  decisionReason: textOf(row, 'decisionReason'),
  packageId: row['packageId']?.toString(),
  billingInvoiceId: row['billingInvoiceId']?.toString(),
  currentTermEndsAt: row['currentTermEndsAt']?.toString(),
  currentTermStartsAt: row['currentTermStartsAt']?.toString(),
  startsAt: row['startsAt']?.toString(),
  endsAt: row['endsAt']?.toString(),
  submittedAt: row['submittedAt']?.toString(),
  reviewedAt: row['reviewedAt']?.toString(),
  createdAt: row['createdAt']?.toString(),
  expiresAt: row['expiresAt']?.toString(),
  version: row['version'] is int ? row['version'] as int : null,
  invitation: row['invitation'] is Map
      ? membershipRecordFromJson(jsonObject(row['invitation']))
      : null,
);
MembershipApplicationView applicationViewFromJson(Json row) {
  final approved = jsonObject(row['approvedBusinessRegistration'] ?? {});
  return MembershipApplicationView(
    application: membershipRecordFromJson(jsonObject(row['application'] ?? {})),
    company: companyRecordFromJson(jsonObject(row['company'] ?? {})),
    approvedRegistrationStatus: textOf(approved, 'status'),
    documents: jsonRows(approved['documents'] ?? []).map(companyDocumentFromJson).toList(),
  );
}
