import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import '../../domain/company_profile_snapshot.dart';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/company_repository.dart';

part 'company_event.dart';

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

class CompanyBloc extends Bloc<CompanyEvent, CompanyState> {
  CompanyBloc(this.repository, this.companyId) : super(const CompanyState()) {
    on<CompanyLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<CompanySaveRequested>((event, emit) => event.settle(() => _onSave(event, emit)));
    on<CompanyRemoveRequested>((event, emit) => event.settle(() => _onRemove(event, emit)));
    on<CompanySetLogoRequested>((event, emit) => event.settle(() => _onSetLogo(event, emit)));
    on<CompanySavePublicSettingsRequested>(_onSavePublicSettings);
  }
  final CompanyRepository repository;
  final String companyId;

  Future<void> _onLoad(CompanyLoadRequested event, Emitter<CompanyState> emit) async {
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

  Future<void> _write(Emitter<CompanyState> emit, Future<void> Function(int version) action) async {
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

  Future<void> _onSave(CompanySaveRequested event, Emitter<CompanyState> emit) {
    final CompanySaveRequested(:resource, :id, :fields) = event;
    return _write(emit, (version) => repository.save(companyId, resource, id, fields, version));
  }

  Future<void> _onRemove(CompanyRemoveRequested event, Emitter<CompanyState> emit) {
    final CompanyRemoveRequested(:resource, :id) = event;
    return _write(emit, (version) => repository.remove(companyId, resource, id, version));
  }

  Future<void> _onSetLogo(CompanySetLogoRequested event, Emitter<CompanyState> emit) {
    final CompanySetLogoRequested(:fileName, :bytes) = event;
    return _write(
      emit,
      (_) => bytes == null
          ? repository.removeLogo(companyId)
          : repository.uploadLogo(companyId, fileName!, bytes),
    );
  }

  Future<void> _onSavePublicSettings(
    CompanySavePublicSettingsRequested event,
    Emitter<CompanyState> emit,
  ) {
    final CompanySavePublicSettingsRequested(:settings) = event;
    return event.settle(() async {
      if (!state.writable) return false;
      await _write(emit, (version) => repository.savePublicSettings(companyId, settings, version));
      return state.failure == null && !state.reloadRequired;
    });
  }
}

int _version(CompanyProfileSnapshot profile) {
  final version = profile.company.version;
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
