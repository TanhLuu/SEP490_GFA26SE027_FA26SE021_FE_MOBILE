import 'package:bizconnect_mobile/features/company/domain/company_document.dart';
import 'package:bizconnect_mobile/features/company/domain/verification_case_view.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/verification_case_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('files already submitted in a returned case count toward the per-type limit', () {
    final view = VerificationCaseView(
      documents: [
        ...List.filled(3, const CompanyDocument(documentType: 'LICENSE', submitted: true)),
        const CompanyDocument(documentType: 'LICENSE'),
      ],
    );
    expect(roomInRound(view, 'LICENSE'), 1);
    expect(roomInRound(view, 'OTHER'), 5);
  });

  test('a dossier with 19 files takes only one more, whatever the type', () {
    final view = VerificationCaseView(
      documents: [
        for (var i = 0; i < 19; i++)
          CompanyDocument(documentType: 'TYPE_${i % 4}', submitted: true),
      ],
    );
    expect(roomInRound(view, 'OTHER'), 1);
    expect(roomInRound(view, 'TYPE_0'), 0);
  });

  test('four files kept from the last round leave room for one more of that type', () {
    final view = VerificationCaseView(
      documents: List.filled(4, const CompanyDocument(documentType: 'LICENSE', submitted: true)),
    );
    expect(roomInRound(view, 'LICENSE'), 1);
  });
}
