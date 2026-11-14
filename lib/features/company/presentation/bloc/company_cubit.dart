import '../../domain/company_profile_snapshot.dart';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/company_repository.dart';

final class CompanyState {
  const CompanyState({
    this.profile,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final CompanyProfileSnapshot? profile;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final bool reloadRequired;

  /// Platform suspension keeps the profile readable; Company refuses every change, so none is offered.
  bool get suspended => profile?.company.status == 'SUSPENDED';
  bool get writable => profile != null && !loading && !busy && !reloadRequired && !suspended;
}

class CompanyCubit extends Cubit<CompanyState> {
  CompanyCubit(this.repository, this.companyId) : super(const CompanyState());
  final CompanyRepository repository;
  final String companyId;

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(CompanyState(profile: state.profile, loading: true));
    try {
      final profile = await repository.ownerProfile(companyId);
      _version(profile);
      if (!isClosed) emit(CompanyState(profile: profile));
    } catch (error) {
      if (!isClosed) {
        emit(
          CompanyState(
            profile: state.profile,
            reloadRequired: true,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> _write(Future<void> Function(int version) action) async {
    if (!state.writable) return;
    final profile = state.profile!;
    emit(CompanyState(profile: profile, busy: true));
    try {
      await action(_version(profile));
      // Child writes increment the COMPANY version. Always reload before another write.
      final fresh = await repository.ownerProfile(companyId);
      if (!isClosed) emit(CompanyState(profile: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(
          CompanyState(
            profile: profile,
            reloadRequired: true,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> save(String resource, String? id, Json fields) =>
      _write((version) => repository.save(companyId, resource, id, fields, version));
  Future<void> remove(String resource, String id) =>
      _write((version) => repository.remove(companyId, resource, id, version));

  /// Replaces (bytes) or removes (null) the company logo.
  Future<void> setLogo(String? fileName, Uint8List? bytes) => _write(
    (_) => bytes == null
        ? repository.removeLogo(companyId)
        : repository.uploadLogo(companyId, fileName!, bytes),
  );

  /// Saves the guest-visible field choices; true when the Company accepted them.
  Future<bool> savePublicSettings(Json settings) async {
    if (!state.writable) return false;
    await _write((version) => repository.savePublicSettings(companyId, settings, version));
    return state.failure == null && !state.reloadRequired;
  }
}

/// Public preview uses the public boundary, so private owner fields cannot leak into the preview.
class PublicCompanyCubit extends Cubit<CompanyState> {
  PublicCompanyCubit(this.repository, this.companyId) : super(const CompanyState());
  final CompanyRepository repository;
  final String companyId;
  Future<void> load() async {
    if (state.loading) return;
    emit(const CompanyState(loading: true));
    try {
      final profile = await repository.publishedProfile(companyId);
      if (!isClosed) emit(CompanyState(profile: profile));
    } catch (error) {
      if (!isClosed) {
        emit(
          CompanyState(
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}

int _version(CompanyProfileSnapshot profile) {
  final version = profile.company.version;
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
