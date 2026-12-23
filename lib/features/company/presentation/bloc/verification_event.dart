part of 'verification_bloc.dart';

sealed class VerificationEvent {
  const VerificationEvent();
}

final class VerificationDocumentRequested extends VerificationEvent with Reply<Uint8List> {
  VerificationDocumentRequested(this.view, this.documentId);
  final VerificationCaseView view;
  final String documentId;
}

final class VerificationLoadRequested extends VerificationEvent with Reply<void> {
  VerificationLoadRequested();
}

final class VerificationCreateChangeRequestRequested extends VerificationEvent with Reply<bool> {
  VerificationCreateChangeRequestRequested(this.values);
  final Json values;
}

final class VerificationUpdateChangeRequestRequested extends VerificationEvent with Reply<bool> {
  VerificationUpdateChangeRequestRequested(this.view, this.values);
  final VerificationCaseView view;
  final Json values;
}

final class VerificationSubmitted extends VerificationEvent with Reply<bool> {
  VerificationSubmitted(this.view);
  final VerificationCaseView view;
}

final class VerificationCancelRequested extends VerificationEvent with Reply<bool> {
  VerificationCancelRequested(this.view);
  final VerificationCaseView view;
}

final class VerificationUploadRequested extends VerificationEvent with Reply<bool> {
  VerificationUploadRequested(this.view, this.documentType, this.fileName, this.bytes);
  final VerificationCaseView view;
  final String documentType;
  final String fileName;
  final Uint8List bytes;
}

final class VerificationDeleteDocumentRequested extends VerificationEvent with Reply<bool> {
  VerificationDeleteDocumentRequested(this.view, this.documentId);
  final VerificationCaseView view;
  final String documentId;
}

/// The first file of the owner's own optional documents; the case is created with it. Answers the id of that case, null
/// when the file was not accepted.
final class VerificationSelfSubmissionStarted extends VerificationEvent with Reply<String?> {
  VerificationSelfSubmissionStarted(this.documentType, this.fileName, this.bytes);
  final String documentType;
  final String fileName;
  final Uint8List bytes;
}

final class VerificationApprovedFileRequested extends VerificationEvent with Reply<Uint8List> {
  VerificationApprovedFileRequested(this.file);
  final CompanyDocumentFile file;
}
