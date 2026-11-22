import 'company_record.dart';
import 'registration_record.dart';
import 'document_requirement.dart';

class RegistrationChecklist {
  const RegistrationChecklist({
    this.types = const [],
    this.missingTypes = const [],
    this.isComplete = false,
  });
  final List<DocumentRequirement> types, missingTypes;
  final bool isComplete;
}

class RegistrationView {
  const RegistrationView({
    this.company = const CompanyRecord(),
    this.registration = const RegistrationRecord(),
    this.checklist = const RegistrationChecklist(),
  });
  final CompanyRecord company;
  final RegistrationRecord registration;
  final RegistrationChecklist checklist;
}

class RegistrationPage {
  const RegistrationPage(this.items, this.page, this.total);
  final List<RegistrationRecord> items;
  final int page, total;
}
