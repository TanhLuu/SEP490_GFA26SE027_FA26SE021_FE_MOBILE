class CompanyProfileChange {
  const CompanyProfileChange({
    this.field = '',
    this.oldValue = '',
    this.newValue = '',
    this.changedAt = '',
  });
  final String field, oldValue, newValue, changedAt;
  String valueFor(String key) => key == 'oldValue'
      ? oldValue
      : key == 'newValue'
      ? newValue
      : '';
}
