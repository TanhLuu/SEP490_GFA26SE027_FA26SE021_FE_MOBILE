class CompanyIndustry {
  const CompanyIndustry({
    this.industryId = '',
    this.name = '',
    this.code = '',
    this.isPrimary = false,
  });
  final String industryId, name, code;
  final bool isPrimary;
}
