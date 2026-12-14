class DocumentRequirement {
  const DocumentRequirement({
    this.code = '',
    this.name = '',
    this.description = '',
    this.isRequired = false,
  });
  final String code;
  final String name;

  /// Guidance the platform gives for the type, such as "both sides".
  final String description;
  final bool isRequired;
}
