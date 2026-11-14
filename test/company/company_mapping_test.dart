import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/company/data/company_profile_mapping.dart';
import 'package:bizconnect_mobile/features/company/data/registration_mapping.dart';
import 'package:bizconnect_mobile/features/company/data/verification_mapping.dart';

void main() {
  test('owner profile keeps identity, version, industries and every public visibility flag', () {
    final profile = companyProfileFromJson({
      'company': {
        'companyId': 'company',
        'displayName': 'Name',
        'legalName': 'Legal',
        'taxId': '001',
        'version': 4,
        'status': 'SUSPENDED',
        'statusReason': 'Reason',
        'foundedDate': '2001-01-02',
        'email': 'mail@test.local',
        'phone': '0123456789',
        'address': 'Address',
        'description': 'Text',
        'logoObjectKey': 'logo',
        'publicShowEmail': true,
      },
      'industries': [
        {'industryId': 'industry', 'name': 'Industry', 'code': '100', 'isPrimary': true},
      ],
    });
    expect(profile.company.version, 4);
    expect(profile.company.statusReason, 'Reason');
    expect(profile.company.publicShowEmail, isTrue);
    expect(profile.company.publicShowPhone, isFalse);
    expect(profile.industries.single.industryId, 'industry');
    expect(profile.company.formValues()['description'], 'Text');
  });
  test(
    'an empty published company stays empty instead of gaining confirmation or contact data',
    () {
      final profile = companyProfileFromJson({'company': {}});
      expect(profile.company.hasValues, isFalse);
      expect(profile.company.verified, isFalse);
      expect(profile.company.representativeName, isEmpty);
      expect(profile.industries, isEmpty);
    },
  );
  test('registration keeps separate company/case versions and required-document checklist', () {
    final view = registrationViewFromJson({
      'company': {'version': 5, 'displayName': 'Name'},
      'registration': {'version': 3, 'registrationId': 'case', 'status': 'NEED_MORE_INFO'},
      'documentChecklist': {
        'isComplete': false,
        'types': [
          {'code': 'LICENSE', 'name': 'License', 'isRequired': true},
        ],
        'missingTypes': [
          {'code': 'LICENSE', 'name': 'License'},
        ],
      },
    });
    expect(view.company.version, 5);
    expect(view.registration.version, 3);
    expect(view.checklist.types.single.isRequired, isTrue);
    expect(view.checklist.missingTypes.single.code, 'LICENSE');
    final document = companyDocumentFromJson({
      'documentId': 'doc',
      'fileName': 'license.pdf',
      'submitted': true,
    });
    expect(document.documentId, 'doc');
    expect(document.submitted, isTrue);
  });
  test(
    'verification retains proposed changes, nullable submission date and document/history data',
    () {
      final view = verificationViewFromJson({
        'case': {
          'caseId': 'case',
          'version': 7,
          'kind': 'CHANGE_REQUEST',
          'status': 'AWAITING_OWNER',
          'proposedEmail': 'new@test.local',
          'dueAt': '2026-12-01',
          'updatedAt': '2026-11-13',
        },
        'documents': [
          {'documentId': 'doc', 'submitted': true, 'contentType': 'image/png'},
        ],
        'uploadableDocuments': [
          {'code': 'LICENSE', 'name': 'License'},
        ],
        'requestedDocuments': [
          {'code': 'LICENSE', 'name': 'License'},
        ],
        'history': [
          {'toStatus': 'AWAITING_OWNER', 'changedAt': '2026-11-13', 'reason': 'Supplement'},
        ],
        'overdue': true,
      });
      expect(view.record.proposal('proposedEmail'), 'new@test.local');
      expect(view.record.submittedAt, isNull);
      expect(view.record.updatedAt, '2026-11-13');
      expect(view.documents.single.submitted, isTrue);
      expect(view.overdue, isTrue);
      expect(view.history.single.reason, 'Supplement');
    },
  );
}
