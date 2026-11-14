part of 'application_bloc.dart';

sealed class ApplicationEvent {
  const ApplicationEvent();
}

final class ApplicationDownloadDocumentRequested extends ApplicationEvent with Reply<Uint8List> {
  ApplicationDownloadDocumentRequested(this.document);
  final String document;
}

final class ApplicationLoadRequested extends ApplicationEvent {
  const ApplicationLoadRequested();
}

final class ApplicationSubmitted extends ApplicationEvent {
  const ApplicationSubmitted();
}
