part of 'business_registration_bloc.dart';

sealed class BusinessRegistrationEvent {
  const BusinessRegistrationEvent();
}

final class BusinessRegistrationDownloadRequested extends BusinessRegistrationEvent
    with Reply<Uint8List> {
  BusinessRegistrationDownloadRequested(this.document);
  final String document;
}

final class BusinessRegistrationLoadRequested extends BusinessRegistrationEvent with Reply<void> {
  BusinessRegistrationLoadRequested();
}

final class BusinessRegistrationCreateRequested extends BusinessRegistrationEvent
    with Reply<String?> {
  BusinessRegistrationCreateRequested(this.fields);
  final Json fields;
}

final class BusinessRegistrationSaveRequested extends BusinessRegistrationEvent with Reply<bool> {
  BusinessRegistrationSaveRequested(this.fields);
  final Json fields;
}

final class BusinessRegistrationSubmitted extends BusinessRegistrationEvent with Reply<bool> {
  BusinessRegistrationSubmitted();
}

final class BusinessRegistrationCancelRequested extends BusinessRegistrationEvent with Reply<bool> {
  BusinessRegistrationCancelRequested();
}

final class BusinessRegistrationDeleteDocumentRequested extends BusinessRegistrationEvent
    with Reply<bool> {
  BusinessRegistrationDeleteDocumentRequested(this.documentId);
  final String documentId;
}

final class BusinessRegistrationUploadRequested extends BusinessRegistrationEvent with Reply<bool> {
  BusinessRegistrationUploadRequested(this.type, this.name, this.bytes);
  final String type;
  final String name;
  final Uint8List bytes;
}
