import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart' show VerificationRepository;

import '../../../community/domain/community_repository.dart';
import '../../../event/domain/event_repository.dart';
import '../../../membership/domain/membership_repository.dart';
import '../../../networking/domain/networking_repository.dart';
import '../../domain/today_plan.dart';
import 'home_today_sources.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'home_today_event.dart';

/// The Business "Hôm nay" timeline: today's meetings, registered events and vote/survey
/// deadlines across every association of the company, plus the tasks without a time (fees,
/// requests, invitations, expiring posts and terms). A source that fails only drops its lines and
/// marks the state [HomeTodayState.incomplete]; only the memberships, which the page needs to know
/// whether the company has an association, report a failure.
final class HomeTodayState {
  HomeTodayState({
    TodayPlan? plan,
    this.memberships = const [],
    this.notices = const [],
    this.loading = false,
    this.loadedOnce = false,
    this.incomplete = false,
    this.noticesIncomplete = false,
    this.failure,
  }) : plan = plan ?? TodayPlan();

  final TodayPlan plan;
  final List<MembershipRecord> memberships;

  /// Notices from every association, unread and important first.
  final List<TodayNotice> notices;
  final bool loading, loadedOnce;

  /// Some lines, or some notices, could not be read.
  final bool incomplete, noticesIncomplete;
  final AppFailure? failure;

  bool get loaded => loadedOnce && !loading && failure == null;
}

class HomeTodayBloc extends Bloc<HomeTodayEvent, HomeTodayState> {
  HomeTodayBloc({
    required this.companyId,
    this.memberships,
    this.events,
    this.community,
    this.networking,
    this.verification,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(HomeTodayState()) {
    on<HomeTodayLoadRequested>(
      (event, emit) => event.settle(() => _onLoad(emit, force: event.force)),
    );
  }

  final String companyId;

  /// Null where a feature is not wired (some tests): its lines are left out.
  final MembershipRepository? memberships;
  final EventRepository? events;
  final CommunityRepository? community;
  final NetworkingRepository? networking;
  final VerificationRepository? verification;
  final DateTime Function() _clock;
  DateTime? _loadedAt;
  bool _stale = false;

  /// The owner opened a page where the day's tasks can change (a vote, a bill, a notice…): the
  /// next load reads them again.
  void markStale() => _stale = true;

  Future<void> _onLoad(Emitter<HomeTodayState> emit, {required bool force}) async {
    if (state.loading) return;
    final now = _clock();
    final age = _loadedAt == null ? null : now.difference(_loadedAt!);
    if (!force &&
        !_stale &&
        state.loaded &&
        age != null &&
        !age.isNegative &&
        age < const Duration(seconds: 45) &&
        _loadedAt!.year == now.year &&
        _loadedAt!.month == now.month &&
        _loadedAt!.day == now.day) {
      return;
    }
    _stale = false;
    emit(_copy(loading: true));
    try {
      final own = memberships == null
          ? const MembershipSnapshot()
          : await MembershipSnapshot.load(memberships!, companyId);
      final sources = TodaySources(
        now: now,
        companyId: companyId,
        names: {for (final m in own.memberships) m.tenantId.toLowerCase(): m.tenantName},
      );
      final available = await _availableAssociations(own, sources);
      final active = own.active.where((m) => available.contains(m.tenantId)).take(5).toList();
      final (found, notices) = await (
        Future.wait([
          Future.value(sources.membershipTasks(own)),
          if (verification != null) sources.documents(verification!),
          for (final member in active)
            sources.association(member, events: events, community: community),
          if (networking != null) sources.networking(networking!),
        ]),
        Future.wait([for (final member in active) sources.notices(member, community)]),
      ).wait;
      if (isClosed) return;
      _loadedAt = _clock();
      emit(
        HomeTodayState(
          plan: TodayPlan.of(
            found
                .expand((items) => items)
                .where((item) => item.tenantId == null || available.contains(item.tenantId)),
            now,
          ),
          memberships: own.memberships,
          notices: notices.expand((n) => n).toList()..sort(TodayNotice.order),
          loadedOnce: true,
          incomplete: sources.incomplete,
          noticesIncomplete: sources.noticesIncomplete,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        _copy(
          loading: false,
          failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
        ),
      );
    }
  }

  Future<Set<String>> _availableAssociations(MembershipSnapshot own, TodaySources sources) async {
    if (memberships == null) return {};
    final tenants = own.memberships.map((m) => m.tenantId).toSet();
    final available = await Future.wait([
      for (final tenant in tenants)
        () async {
          try {
            return (await memberships!.readAssociationAvailability(tenant)).status == 'ACTIVE'
                ? tenant
                : null;
          } catch (_) {
            sources.incomplete = true;
            return null;
          }
        }(),
    ]);
    return available.whereType<String>().toSet();
  }

  HomeTodayState _copy({required bool loading, AppFailure? failure}) => HomeTodayState(
    plan: state.plan,
    memberships: state.memberships,
    notices: state.notices,
    loading: loading,
    loadedOnce: state.loadedOnce,
    incomplete: state.incomplete,
    noticesIncomplete: state.noticesIncomplete,
    failure: failure,
  );
}
