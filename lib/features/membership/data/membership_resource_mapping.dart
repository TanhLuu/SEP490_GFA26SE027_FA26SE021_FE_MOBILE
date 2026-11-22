import '../../../core/network/json_readers.dart';
import '../domain/association_identity.dart';
import '../domain/association_profile.dart';
import '../domain/association_availability.dart';
import '../domain/membership_history_entry.dart';
import '../domain/allowance_field.dart';
import '../domain/allowance_usage.dart';
import '../domain/association_summary.dart';

AssociationProfile associationProfileFromJson(Json row) => AssociationProfile(
  displayName: textOf(row, 'displayName'),
  shortName: textOf(row, 'shortName'),
  description: textOf(row, 'description'),
  contactEmail: textOf(row, 'contactEmail'),
  contactPhone: textOf(row, 'contactPhone'),
  addressText: textOf(row, 'addressText'),
);
AssociationAvailability associationAvailabilityFromJson(Json row) =>
    AssociationAvailability(status: textOf(row, 'status'));
MembershipHistoryEntry membershipHistoryFromJson(Json row) => MembershipHistoryEntry(
  eventType: textOf(row, 'eventType'),
  reason: textOf(row, 'reason'),
  occurredAt: textOf(row, 'occurredAt'),
);
AllowanceField allowanceFieldFromJson(Json row) => AllowanceField(
  fieldName: textOf(row, 'fieldName'),
  name: textOf(row, 'name'),
  unit: textOf(row, 'unit'),
);
AllowanceUsage allowanceUsageFromJson(Json row) => AllowanceUsage(
  fieldName: textOf(row, 'fieldName'),
  name: textOf(row, 'name'),
  unit: textOf(row, 'unit'),
  periodEnd: row['periodEnd'] is String ? row['periodEnd'] as String : null,
  limit: row['limit'] as num?,
  used: row['used'] as num?,
  remaining: row['remaining'] as num?,
);
AssociationSummary associationSummaryFromJson(Json row, {Json? relationship}) => AssociationSummary(
  tenantId: textOf(row, 'tenantId'),
  displayName: textOf(row, 'displayName'),
  shortName: textOf(row, 'shortName'),
  legalVerifiedAt: textOf(row, 'legalVerifiedAt'),
  relationship: relationship == null
      ? null
      : AssociationRelationship(
          membershipId: relationship['membershipId'] as String?,
          membershipStatus: textOf(relationship, 'membershipStatus'),
          applicationStatus: textOf(relationship, 'applicationStatus'),
        ),
);

AssociationIdentity associationIdentityFromJson(Json row) => AssociationIdentity(
  subdomain: textOf(row, 'subdomain'),
  logoUrl: textOf(row, 'logoUrl'),
  primaryColor: textOf(row, 'primaryColor'),
);
