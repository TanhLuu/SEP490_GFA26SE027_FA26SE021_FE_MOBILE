import 'networking_models_helpers.dart';

final class CardPreview {
  const CardPreview({
    required this.companyId,
    required this.companyDisplayName,
    this.representativeName,
    this.legalName,
    this.taxId,
    this.description,
    this.email,
    this.phone,
    this.address,
    this.foundedDate,
    this.verified = false,
    this.industries = const [],
  });
  factory CardPreview.fromJson(Object? value) {
    final row = networkingMap(value);
    return CardPreview(
      companyId: networkingString(row, 'companyId'),
      companyDisplayName: networkingString(row, 'companyDisplayName'),
      representativeName: networkingOptional(row, 'representativeName'),
      legalName: networkingOptional(row, 'legalName'),
      taxId: networkingOptional(row, 'taxId'),
      description: networkingOptional(row, 'description'),
      email: networkingOptional(row, 'email'),
      phone: networkingOptional(row, 'phone'),
      address: networkingOptional(row, 'address'),
      foundedDate: networkingOptional(row, 'foundedDate'),
      verified: row['verified'] == true,
      industries: (row['industries'] as List? ?? const [])
          .map((item) => networkingString(networkingMap(item), 'name'))
          .toList(),
    );
  }
  final String companyId, companyDisplayName;
  final String? representativeName,
      legalName,
      taxId,
      description,
      email,
      phone,
      address,
      foundedDate;
  final bool verified;
  final List<String> industries;
}
