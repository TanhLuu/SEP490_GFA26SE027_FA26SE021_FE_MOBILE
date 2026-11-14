part of 'company_bloc.dart';

sealed class CompanyEvent {
  const CompanyEvent();
}

final class CompanyLoadRequested extends CompanyEvent with Reply<void> {
  CompanyLoadRequested();
}

final class CompanySaveRequested extends CompanyEvent with Reply<void> {
  CompanySaveRequested(this.resource, this.id, this.fields);
  final String resource;
  final String? id;
  final Json fields;
}

final class CompanyRemoveRequested extends CompanyEvent with Reply<void> {
  CompanyRemoveRequested(this.resource, this.id);
  final String resource;
  final String id;
}

/// Replaces (bytes) or removes (null) the company logo.
final class CompanySetLogoRequested extends CompanyEvent with Reply<void> {
  CompanySetLogoRequested(this.fileName, this.bytes);
  final String? fileName;
  final Uint8List? bytes;
}

/// Saves the guest-visible field choices; true when the Company accepted them.
final class CompanySavePublicSettingsRequested extends CompanyEvent with Reply<bool> {
  CompanySavePublicSettingsRequested(this.settings);
  final Json settings;
}
