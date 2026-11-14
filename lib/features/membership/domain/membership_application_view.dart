import '../../company/domain/company_record.dart';
import '../../company/domain/company_document.dart';
import 'membership_record.dart';

class MembershipApplicationView {
  const MembershipApplicationView({
    this.application = const MembershipRecord(),
    this.company = const CompanyRecord(),
    this.approvedRegistrationStatus = '',
    this.documents = const [],
  });
  final MembershipRecord application;
  final CompanyRecord company;
  final String approvedRegistrationStatus;
  final List<CompanyDocument> documents;
}
