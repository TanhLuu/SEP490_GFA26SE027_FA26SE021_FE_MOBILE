import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/membership_repository.dart';

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

final class MembershipListState {
  const MembershipListState({
    this.rows = const [],
    this.loading = false,
    this.busy = false,
    this.failure,
    this.page = 0,
    this.total = 0,
    this.reloadRequired = false,
    this.acceptedApplicationId,
  });
  final List<Json> rows;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final int page;
  final int total;
  final bool reloadRequired;
  final String? acceptedApplicationId;
  bool get hasMore => page * 20 < total;
}

class MembershipListCubit extends Cubit<MembershipListState> {
  MembershipListCubit(
    this.repository,
    this.companyId, {
    this.invitations = false,
    this.applications = false,
  }) : super(const MembershipListState());
  final MembershipRepository repository;
  final String companyId;
  final bool invitations;
  final bool applications;
  Future<void> load({bool more = false}) async {
    if (state.loading || state.busy) return;
    final previous = state;
    emit(
      MembershipListState(
        rows: previous.rows,
        loading: true,
        page: previous.page,
        total: previous.total,
      ),
    );
    try {
      final page = more ? previous.page + 1 : 1;
      final result = await (applications
          ? repository.applications(companyId, page)
          : invitations
          ? repository.invitations(companyId, page)
          : repository.memberships(companyId, page));
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: more ? [...previous.rows, ...result.items] : result.items,
            page: result.page,
            total: result.total,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            failure: _failure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }

  Future<void> respond(String id, bool accept) async {
    if (state.busy || state.loading || state.reloadRequired) return;
    final previous = state;
    emit(
      MembershipListState(
        rows: previous.rows,
        busy: true,
        page: previous.page,
        total: previous.total,
      ),
    );
    try {
      final result = await repository.respondInvitation(companyId, id, accept);
      if (!isClosed) {
        final applicationId = accept
            ? textOf(jsonObject(jsonObject(result['application'])['application']), 'applicationId')
            : null;
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            acceptedApplicationId: applicationId,
            reloadRequired: true,
          ),
        );
        // Acceptance submits the approved dossier; membership still needs association approval and payment.
        if (!accept) await load();
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            failure: _failure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }
}

final class ApplicationState {
  const ApplicationState({
    this.view,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final Json? view;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final bool reloadRequired;
  Json get application => jsonObject(view!['application']);
  bool get editable =>
      view != null && !loading && !busy && !reloadRequired && application['status'] == 'DRAFT';
  bool get complete =>
      view != null &&
      jsonObject(view!['approvedBusinessRegistration'] ?? const <String, dynamic>{})['status'] ==
          'APPROVED' &&
      jsonObject(view!['company'])['status'] == 'ACTIVE';
  bool get canSubmit => editable && complete;
}

class ApplicationCubit extends Cubit<ApplicationState> {
  ApplicationCubit(this.repository, this.companyId, this.id) : super(const ApplicationState());
  final MembershipRepository repository;
  final String companyId;
  final String id;
  Future<Json> _load() async {
    final view = await repository.application(id);
    final application = jsonObject(view['application']);
    if (application['companyId'] != companyId) throw const AppFailure(FailureCategory.forbidden);
    versionOf(application);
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
        emit(ApplicationState(view: state.view, failure: _failure(error), reloadRequired: true));
      }
    }
  }

  Future<void> _write(Future<void> Function(int) action) async {
    if (!state.editable) return;
    final view = state.view;
    final version = versionOf(state.application);
    emit(ApplicationState(view: view, busy: true));
    try {
      await action(version);
      final fresh = await _load();
      if (!isClosed) emit(ApplicationState(view: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(ApplicationState(view: view, failure: _failure(error), reloadRequired: true));
      }
    }
  }

  Future<void> submit() async {
    if (!state.canSubmit) return;
    await _write((v) => repository.submit(id, v));
  }
}

final class MemberDetailState {
  const MemberDetailState({
    this.member,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final Json? member;
  final bool loading, busy, reloadRequired;
  final AppFailure? failure;
  bool get writable => member != null && !loading && !busy && !reloadRequired;
}

class MemberDetailCubit extends Cubit<MemberDetailState> {
  MemberDetailCubit(this.repository, this.companyId, this.id) : super(const MemberDetailState());
  final MembershipRepository repository;
  final String companyId, id;
  Future<Json> _snapshot() async {
    final member = await repository.membership(companyId, id);
    versionOf(member);
    return member;
  }

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(MemberDetailState(member: state.member, loading: true));
    try {
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(
          MemberDetailState(member: state.member, failure: _failure(error), reloadRequired: true),
        );
      }
    }
  }

  Future<void> leave() async {
    if (!state.writable || state.member!['status'] == 'CANCELLED') return;
    final old = state.member!;
    emit(MemberDetailState(member: old, busy: true));
    try {
      await repository.leave(companyId, id, versionOf(old));
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(MemberDetailState(member: old, failure: _failure(error), reloadRequired: true));
      }
    }
  }

  /// A pending purchase blocked leaving: confirm cancellation and leave in one request. The refusal asked for a
  /// reload, so the current version is read first.
  Future<void> leaveCancellingPending() async {
    if (state.busy || state.loading || state.member == null) return;
    final old = state.member!;
    emit(MemberDetailState(member: old, busy: true));
    try {
      final current = await _snapshot();
      if (current['status'] != 'CANCELLED') {
        await repository.leave(companyId, id, versionOf(current), cancelPendingPurchase: true);
      }
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(MemberDetailState(member: old, failure: _failure(error), reloadRequired: true));
      }
    }
  }
}
