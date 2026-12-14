import '../../../core/network/json_readers.dart';
import 'company_profile_mapping.dart';
import '../domain/registration_record.dart';
import '../domain/company_document.dart';
import '../domain/registration_history_entry.dart';
import '../domain/document_requirement.dart';
import '../domain/registration_view.dart';

RegistrationRecord registrationRecordFromJson(Json row) => RegistrationRecord(
  registrationId: textOf(row, 'registrationId'),
  companyId: textOf(row, 'companyId'),
  displayName: textOf(row, 'displayName'),
  legalName: textOf(row, 'legalName'),
  taxId: textOf(row, 'taxId'),
  status: textOf(row, 'status'),
  decisionReason: textOf(row, 'decisionReason'),
  submittedAt: textOf(row, 'submittedAt'),
  reviewedAt: textOf(row, 'reviewedAt'),
  version: row['version'] is int ? row['version'] as int : null,
);
CompanyDocument companyDocumentFromJson(Json row) => CompanyDocument(
  documentId: textOf(row, 'documentId'),
  documentType: textOf(row, 'documentType'),
  documentTypeName: textOf(row, 'documentTypeName'),
  fileName: textOf(row, 'fileName'),
  contentType: textOf(row, 'contentType'),
  submitted: row['submitted'] == true,
);
RegistrationHistoryEntry registrationHistoryFromJson(Json row) => RegistrationHistoryEntry(
  fromStatus: textOf(row, 'fromStatus'),
  toStatus: textOf(row, 'toStatus'),
  reason: textOf(row, 'reason'),
  changedAt: textOf(row, 'changedAt'),
);
DocumentRequirement documentRequirementFromJson(Json row) => DocumentRequirement(
  code: textOf(row, 'code'),
  name: textOf(row, 'name'),
  description: textOf(row, 'description'),
  isRequired: row['isRequired'] == true,
);
RegistrationView registrationViewFromJson(Json row) {
  final checklist = jsonObject(row['documentChecklist'] ?? {});
  return RegistrationView(
    company: companyRecordFromJson(jsonObject(row['company'] ?? {})),
    registration: registrationRecordFromJson(jsonObject(row['registration'] ?? {})),
    checklist: RegistrationChecklist(
      types: jsonRows(checklist['types'] ?? []).map(documentRequirementFromJson).toList(),
      missingTypes: jsonRows(
        checklist['missingTypes'] ?? [],
      ).map(documentRequirementFromJson).toList(),
      isComplete: checklist['isComplete'] == true,
    ),
  );
}

RegistrationPage registrationPageFromJson(Json row) => RegistrationPage(
  jsonRows(row['items']).map(registrationRecordFromJson).toList(),
  (row['page'] as num).toInt(),
  (row['total'] as num).toInt(),
);
