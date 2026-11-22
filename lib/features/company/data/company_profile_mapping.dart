import '../../../core/network/json_readers.dart';
import '../domain/company_record.dart';
import '../domain/company_industry.dart';
import '../domain/company_profile_snapshot.dart';

CompanyRecord companyRecordFromJson(Json row) => CompanyRecord(
  hasValues: row.isNotEmpty,
  companyId: textOf(row, 'companyId'),
  displayName: textOf(row, 'displayName'),
  legalName: textOf(row, 'legalName'),
  taxId: textOf(row, 'taxId'),
  description: textOf(row, 'description'),
  email: textOf(row, 'email'),
  phone: textOf(row, 'phone'),
  address: textOf(row, 'address'),
  foundedDate: textOf(row, 'foundedDate'),
  logoObjectKey: textOf(row, 'logoObjectKey'),
  status: textOf(row, 'status'),
  statusReason: textOf(row, 'statusReason'),
  representativeName: textOf(row, 'representativeName'),
  verified: row['verified'] == true,
  publicShowDescription: row['publicShowDescription'] == true,
  publicShowFoundedDate: row['publicShowFoundedDate'] == true,
  publicShowEmail: row['publicShowEmail'] == true,
  publicShowPhone: row['publicShowPhone'] == true,
  publicShowAddress: row['publicShowAddress'] == true,
  publicShowRepresentative: row['publicShowRepresentative'] == true,
  version: row['version'] is int ? row['version'] as int : null,
);
CompanyIndustry companyIndustryFromJson(Json row) => CompanyIndustry(
  industryId: textOf(row, 'industryId'),
  name: textOf(row, 'name'),
  code: textOf(row, 'code'),
  isPrimary: row['isPrimary'] == true,
);
CompanyProfileSnapshot companyProfileFromJson(Json row) => CompanyProfileSnapshot(
  company: companyRecordFromJson(jsonObject(row['company'] ?? {})),
  industries: jsonRows(row['industries'] ?? []).map(companyIndustryFromJson).toList(),
);
