import 'company_record.dart';
import 'company_industry.dart';

class CompanyProfileSnapshot {
  const CompanyProfileSnapshot({this.company = const CompanyRecord(), this.industries = const []});
  final CompanyRecord company;
  final List<CompanyIndustry> industries;
}
