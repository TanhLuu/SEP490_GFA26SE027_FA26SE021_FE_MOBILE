import 'dart:typed_data';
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
  MembershipListCubit(this.repository, this.companyId, {this.invitations = false})
    : super(const MembershipListState());
  final MembershipRepository repository;
  final String companyId;
  final bool invitations;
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
      final result = await (invitations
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
        // Accept creates a DRAFT application, never an active membership.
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
      view != null &&
      !loading &&
      !busy &&
      !reloadRequired &&
      const ['DRAFT', 'NEED_MORE_INFO'].contains(application['status']);
  bool get complete =>
      view != null &&
      jsonRows(view!['requirements'])
          .where((r) => r['isRequiredSnapshot'] == true)
          .every(
            (r) => r['requirementTypeSnapshot'] == 'INFORMATION'
                ? textOf(r, 'responseText').trim().isNotEmpty
                : jsonRows(
                    view!['documents'],
                  ).any((d) => d['applicationRequirementId'] == r['applicationRequirementId']),
          );
  bool get canSubmit =>
      editable &&
      complete &&
      (application['status'] != 'NEED_MORE_INFO' ||
          jsonRows(view!['informationRequests']).every((r) => r['status'] != 'OPEN'));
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

  Future<void> answer(String requirementId, String? response) =>
      _write((v) => repository.respondRequirement(id, requirementId, response, v));
  Future<void> document(
    String? documentId,
    Json fields,
    Uint8List bytes,
    String fileName,
    String contentType,
  ) => _write(
    (v) => repository.saveDocument(id, documentId, fields, v, bytes, fileName, contentType),
  );
  Future<void> respond(String requestId, String response) =>
      _write((v) => repository.respondInformation(id, requestId, response, v));
  Future<void> tier(String? tierId) => _write((v) => repository.updateApplication(id, tierId, v));
  Future<void> submit() async {
    if (!state.canSubmit) return;
    final resubmit = state.application['status'] == 'NEED_MORE_INFO';
    await _write((v) => repository.submit(id, v, resubmit));
  }
}

final class MemberDetailState {
  const MemberDetailState({
    this.member,
    this.contacts = const [],
    this.changes = const [],
    this.offers = const [],
    this.changePage = 1,
    this.changeTotal = 0,
    this.offerPage = 1,
    this.offerTotal = 0,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final Json? member;
  final List<Json> contacts;
  final List<Json> changes;
  final List<Json> offers;
  final int changePage, changeTotal, offerPage, offerTotal;
  final bool loading, busy, reloadRequired;
  final AppFailure? failure;
  bool get writable => member != null && !loading && !busy && !reloadRequired;
  bool get active => member?['status'] == 'ACTIVE';
}

class MemberDetailCubit extends Cubit<MemberDetailState> {
  MemberDetailCubit(this.repository, this.companyId, this.id) : super(const MemberDetailState());
  final MembershipRepository repository;
  final String companyId, id;
  Future<MemberDetailState> _snapshot() async {
    final member = await repository.membership(companyId, id);
    versionOf(member);
    final contacts = await repository.contacts(companyId, id);
    final changes = await repository.changes(companyId, id, 1);
    final offers = await repository.offers(companyId, id, 1);
    return MemberDetailState(
      member: member,
      contacts: contacts,
      changes: changes.items,
      changeTotal: changes.total,
      offers: offers.items,
      offerTotal: offers.total,
    );
  }

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(MemberDetailState(member: state.member, loading: true));
    try {
      final snapshot = await _snapshot();
      if (!isClosed) emit(snapshot);
    } catch (error) {
      if (!isClosed) {
        emit(
          MemberDetailState(member: state.member, failure: _failure(error), reloadRequired: true),
        );
      }
    }
  }

  Future<void> _write(Future<void> Function(int) action) async {
    if (!state.writable) return;
    final old = state;
    emit(
      MemberDetailState(
        member: old.member,
        contacts: old.contacts,
        changes: old.changes,
        offers: old.offers,
        busy: true,
      ),
    );
    try {
      await action(versionOf(old.member!));
      final snapshot = await _snapshot();
      if (!isClosed) emit(snapshot);
    } catch (error) {
      if (!isClosed) {
        emit(
          MemberDetailState(
            member: old.member,
            contacts: old.contacts,
            changes: old.changes,
            offers: old.offers,
            failure: _failure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }

  Future<void> more(bool offers) async {
    if (!state.writable) return;
    final old = state;
    emit(
      MemberDetailState(
        member: old.member,
        contacts: old.contacts,
        changes: old.changes,
        offers: old.offers,
        busy: true,
      ),
    );
    try {
      final page = await (offers
          ? repository.offers(companyId, id, old.offerPage + 1)
          : repository.changes(companyId, id, old.changePage + 1));
      if (!isClosed) {
        emit(
          MemberDetailState(
            member: old.member,
            contacts: old.contacts,
            changes: offers ? old.changes : [...old.changes, ...page.items],
            changePage: offers ? old.changePage : page.page,
            changeTotal: offers ? old.changeTotal : page.total,
            offers: offers ? [...old.offers, ...page.items] : old.offers,
            offerPage: offers ? page.page : old.offerPage,
            offerTotal: offers ? page.total : old.offerTotal,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MemberDetailState(
            member: old.member,
            contacts: old.contacts,
            changes: old.changes,
            offers: old.offers,
            failure: _failure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }

  Future<void> createChange(Json fields) =>
      _write((v) => repository.createChange(companyId, id, fields, v));
  Future<void> cancelChange(String requestId) =>
      _write((v) => repository.cancelChange(companyId, id, requestId, v));
  Future<void> saveOffer(String? offerId, Json fields) =>
      _write((v) => repository.saveOffer(companyId, id, offerId, fields, v));
  Future<void> transitionOffer(String offerId, String action) =>
      _write((v) => repository.transitionOffer(companyId, id, offerId, action, v));
}
