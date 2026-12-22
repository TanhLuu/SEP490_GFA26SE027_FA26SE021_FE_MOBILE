import '../../../core/network/json_readers.dart';
import 'registration_mapping.dart';
import '../domain/company_documents.dart';
import '../domain/verification_case.dart';
import '../domain/verification_case_view.dart';
import '../domain/company_profile_change.dart';

VerificationCase verificationCaseFromJson(Json row) => VerificationCase(
  caseId: textOf(row, 'caseId'),
  kind: textOf(row, 'kind'),
  status: textOf(row, 'status'),
  severity: textOf(row, 'severity'),
  suspendedByCase: row['suspendedByCase'] == true,
  reason: textOf(row, 'reason'),
  decisionReason: textOf(row, 'decisionReason'),
  proposedLegalName: textOf(row, 'proposedLegalName'),
  proposedTaxId: textOf(row, 'proposedTaxId'),
  proposedDisplayName: textOf(row, 'proposedDisplayName'),
  proposedEmail: textOf(row, 'proposedEmail'),
  proposedPhone: textOf(row, 'proposedPhone'),
  proposedAddress: textOf(row, 'proposedAddress'),
  proposedFoundedDate: textOf(row, 'proposedFoundedDate'),
  submittedAt: row['submittedAt']?.toString(),
  updatedAt: row['updatedAt']?.toString(),
  dueAt: row['dueAt']?.toString(),
  decidedAt: row['decidedAt']?.toString(),
  version: row['version'] is int ? row['version'] as int : null,
);
VerificationCaseView verificationViewFromJson(Json row) => VerificationCaseView(
  record: verificationCaseFromJson(jsonObject(row['case'] ?? {})),
  documents: jsonRows(row['documents'] ?? []).map(companyDocumentFromJson).toList(),
  uploadableDocuments: jsonRows(
    row['uploadableDocuments'] ?? [],
  ).map(documentRequirementFromJson).toList(),
  requestedDocuments: jsonRows(
    row['requestedDocuments'] ?? [],
  ).map(documentRequirementFromJson).toList(),
  history: jsonRows(row['history'] ?? []).map(registrationHistoryFromJson).toList(),
  overdue: row['overdue'] == true,
  selfSubmitted: row['selfSubmitted'] == true,
);
CompanyDocuments companyDocumentsFromJson(Json row) => CompanyDocuments(
  blockedReason: textOf(row, 'blockedReason'),
  items: [
    for (final item in jsonRows(row['documents'] ?? []))
      CompanyDocumentItem(
        code: textOf(item, 'code'),
        name: textOf(item, 'name'),
        description: textOf(item, 'description'),
        required: item['required'] == true,
        approvedAt: item['approvedAt']?.toString(),
        approvedFiles: [
          for (final file in jsonRows(item['approvedFiles'] ?? []))
            CompanyDocumentFile(
              registrationId: textOf(file, 'registrationId'),
              caseId: textOf(file, 'caseId'),
              documentId: textOf(file, 'documentId'),
              fileName: textOf(file, 'fileName'),
              contentType: textOf(file, 'contentType'),
            ),
        ],
        progress: textOf(item, 'progress'),
        canAdd: item['canAdd'] == true,
      ),
  ],
);
CompanyProfileChange profileChangeFromJson(Json row) => CompanyProfileChange(
  field: textOf(row, 'field'),
  oldValue: textOf(row, 'oldValue'),
  newValue: textOf(row, 'newValue'),
  changedAt: textOf(row, 'changedAt'),
);
