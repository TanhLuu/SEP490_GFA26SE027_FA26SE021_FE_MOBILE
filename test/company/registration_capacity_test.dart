import 'package:bizconnect_mobile/features/company/domain/company_document.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/business_registration_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('two retained files leave eighteen slots and three of the same type', () {
    final state = BusinessRegistrationState(
      documents: List.filled(2, const CompanyDocument(documentType: 'LICENSE', submitted: true)),
    );
    expect(state.remainingFiles, 18);
    expect(state.roomFor('LICENSE'), 3);
    expect(state.roomFor('OTHER'), 5);
  });

  test('multi-file selection respects remaining dossier capacity', () {
    for (final count in [19, 20, 21]) {
      final state = BusinessRegistrationState(
        documents: List.generate(
          count,
          (i) => CompanyDocument(documentType: 'TYPE_${i ~/ 5}', submitted: i < 10),
        ),
      );
      expect(state.roomFor('TYPE_0'), 0);
      expect(state.roomFor('OTHER'), count == 19 ? 1 : 0);
    }
  });
}
