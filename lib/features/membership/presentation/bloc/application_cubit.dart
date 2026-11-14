import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/membership_repository.dart';
import '../../../../core/error/as_failure.dart';
import 'membership_version.dart';

final class ApplicationState {
  const ApplicationState({
    this.view,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final MembershipApplicationView? view;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final bool reloadRequired;
  MembershipRecord get application => view!.application;
  bool get editable =>
      view != null && !loading && !busy && !reloadRequired && application.status == 'DRAFT';
  bool get complete =>
      view != null &&
      view!.approvedRegistrationStatus == 'APPROVED' &&
      view!.company.status == 'ACTIVE';
  bool get canSubmit => editable && complete;
}

class ApplicationCubit extends Cubit<ApplicationState> {
  ApplicationCubit(this.repository, this.companyId, this.id) : super(const ApplicationState());
  final MembershipRepository repository;
  final String companyId;
  final String id;
  Future<Uint8List> downloadDocument(String document) => repository.downloadDocument(id, document);
  Future<MembershipApplicationView> _load() async {
    final view = await repository.readApplication(id);
    final application = view.application;
    if (application.companyId != companyId) throw const AppFailure(FailureCategory.forbidden);
    membershipVersion(application.version);
    return view;
  }

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(ApplicationState(view: state.view, loading: true));
    try {
      final view = await _load();
      if (!isClosed) emit(ApplicationState(view: view));
    } catch (error) {
      if (!isClosed) {
        emit(ApplicationState(view: state.view, failure: asFailure(error), reloadRequired: true));
      }
    }
  }

  Future<void> _write(Future<void> Function(int) action) async {
    if (!state.editable) return;
    final view = state.view;
    final version = membershipVersion(state.application.version);
    emit(ApplicationState(view: view, busy: true));
    try {
      await action(version);
      final fresh = await _load();
      if (!isClosed) emit(ApplicationState(view: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(ApplicationState(view: view, failure: asFailure(error), reloadRequired: true));
      }
    }
  }

  Future<void> submit() async {
    if (!state.canSubmit) return;
    await _write((v) => repository.submit(id, v));
  }
}
