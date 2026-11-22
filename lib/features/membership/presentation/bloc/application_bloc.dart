import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/membership_repository.dart';
import '../../../../core/error/as_failure.dart';
import 'membership_version.dart';

part 'application_event.dart';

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

  /// A draft or a request still waiting for the association.
  bool get canWithdraw =>
      view != null &&
      !loading &&
      !busy &&
      !reloadRequired &&
      (application.status == 'DRAFT' || application.status == 'SUBMITTED');
}

class ApplicationBloc extends Bloc<ApplicationEvent, ApplicationState> {
  ApplicationBloc(this.repository, this.companyId, this.id) : super(const ApplicationState()) {
    on<ApplicationDownloadDocumentRequested>(_onDownloadDocument);
    on<ApplicationLoadRequested>(_onLoad);
    on<ApplicationSubmitted>(_onSubmit);
    on<ApplicationWithdrawRequested>(_onWithdraw);
  }
  final MembershipRepository repository;
  final String companyId;
  final String id;
  Future<void> _onDownloadDocument(
    ApplicationDownloadDocumentRequested event,
    Emitter<ApplicationState> emit,
  ) {
    final ApplicationDownloadDocumentRequested(:document) = event;
    return event.settle(() => repository.downloadDocument(id, document));
  }

  Future<MembershipApplicationView> _load() async {
    final view = await repository.readApplication(id);
    final application = view.application;
    if (application.companyId != companyId) throw const AppFailure(FailureCategory.forbidden);
    membershipVersion(application.version);
    return view;
  }

  Future<void> _onLoad(ApplicationLoadRequested event, Emitter<ApplicationState> emit) async {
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

  Future<void> _write(
    Emitter<ApplicationState> emit,
    Future<void> Function(int) action, {
    bool allowed = false,
  }) async {
    if (!state.editable && !allowed) return;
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

  Future<void> _onSubmit(ApplicationSubmitted event, Emitter<ApplicationState> emit) async {
    if (!state.canSubmit) return;
    await _write(emit, (v) => repository.submit(id, v));
  }

  Future<void> _onWithdraw(
    ApplicationWithdrawRequested event,
    Emitter<ApplicationState> emit,
  ) async {
    if (!state.canWithdraw) return;
    await _write(emit, (v) => repository.withdrawApplication(id, v), allowed: true);
  }
}
