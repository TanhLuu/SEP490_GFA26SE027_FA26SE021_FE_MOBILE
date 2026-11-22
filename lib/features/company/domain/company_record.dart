/// Company values shared by owner and guest views; absent public fields stay absent/empty.
class CompanyRecord {
  const CompanyRecord({
    this.companyId = '',
    this.displayName = '',
    this.legalName = '',
    this.taxId = '',
    this.description = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.foundedDate = '',
    this.logoObjectKey = '',
    this.status = '',
    this.statusReason = '',
    this.representativeName = '',
    this.verified = false,
    this.publicShowDescription = false,
    this.publicShowFoundedDate = false,
    this.publicShowEmail = false,
    this.publicShowPhone = false,
    this.publicShowAddress = false,
    this.publicShowRepresentative = false,
    this.version,
    this.hasValues = false,
  });
  final String companyId;
  final String displayName;
  final String legalName;
  final String taxId;
  final String description;
  final String email;
  final String phone;
  final String address;
  final String foundedDate;
  final String logoObjectKey;
  final String status;
  final String statusReason;
  final String representativeName;
  final bool verified;
  final bool publicShowDescription;
  final bool publicShowFoundedDate;
  final bool publicShowEmail;
  final bool publicShowPhone;
  final bool publicShowAddress;
  final bool publicShowRepresentative;
  final int? version;
  final bool hasValues;

  /// Used only by metadata-driven forms and the fixed display-field definitions.
  Object? field(String key) => switch (key) {
    'companyId' => companyId,
    'displayName' => displayName,
    'legalName' => legalName,
    'taxId' => taxId,
    'description' => description,
    'email' => email,
    'phone' => phone,
    'address' => address,
    'foundedDate' => foundedDate,
    'logoObjectKey' => logoObjectKey,
    'status' => status,
    'statusReason' => statusReason,
    'representativeName' => representativeName,
    'verified' => verified,
    'publicShowDescription' => publicShowDescription,
    'publicShowFoundedDate' => publicShowFoundedDate,
    'publicShowEmail' => publicShowEmail,
    'publicShowPhone' => publicShowPhone,
    'publicShowAddress' => publicShowAddress,
    'publicShowRepresentative' => publicShowRepresentative,
    'version' => version,
    _ => null,
  };
  String text(String key) => field(key)?.toString() ?? '';
  Map<String, Object?> formValues() => {
    'companyId': companyId,
    'displayName': displayName,
    'legalName': legalName,
    'taxId': taxId,
    'description': description,
    'email': email,
    'phone': phone,
    'address': address,
    'foundedDate': foundedDate,
    'logoObjectKey': logoObjectKey,
    'status': status,
    'statusReason': statusReason,
    'representativeName': representativeName,
  };
  CompanyRecord withDisplay({
    String? representativeName,
    String? email,
    String? phone,
    String? address,
  }) => CompanyRecord(
    companyId: companyId,
    displayName: displayName,
    legalName: legalName,
    taxId: taxId,
    description: description,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    foundedDate: foundedDate,
    logoObjectKey: logoObjectKey,
    status: status,
    statusReason: statusReason,
    representativeName: representativeName ?? this.representativeName,
    verified: verified,
    publicShowDescription: publicShowDescription,
    publicShowFoundedDate: publicShowFoundedDate,
    publicShowEmail: publicShowEmail,
    publicShowPhone: publicShowPhone,
    publicShowAddress: publicShowAddress,
    publicShowRepresentative: publicShowRepresentative,
    version: version,
    hasValues: hasValues,
  );
}
