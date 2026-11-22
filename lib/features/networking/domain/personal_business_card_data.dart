import 'networking_models_helpers.dart';
import 'card_preview.dart';

/// Company profile and a deterministic routing payload; no issued token is persisted.
final class PersonalBusinessCardData {
  const PersonalBusinessCardData(this.details, this.qrData);
  factory PersonalBusinessCardData.fromJson(Object? value) {
    final row = networkingMap(value);
    return PersonalBusinessCardData(
      CardPreview.fromJson(row['details']),
      networkingString(row, 'qrData'),
    );
  }
  final CardPreview details;
  final String qrData;
}
