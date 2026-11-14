import 'dart:typed_data';
import 'package:bizconnect_mobile/features/membership/data/membership_resource_mapping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/company/data/company_logo_cache.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/company_logo_cubit.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_profile_cubit.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_availability_cubit.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_history_cubit.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/meeting_history_cubit.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/measurement_units_cubit.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/directory_preview_cubit.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/directory_search_cubit.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/company_posts_cubit.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/chat_file_cubit.dart';

mixin _ResourceResponses {
  bool fail = false;
  int logos = 0, files = 0;
  final calls = <String>[];
  T result<T>(String call, T value) {
    calls.add(call);
    if (fail) throw const AppFailure(FailureCategory.network);
    return value;
  }

  Future<AssociationProfile> readAssociationProfile(String id) async =>
      associationProfileFromJson(result('profile:$id', {'displayName': 'A'}));
  Future<AssociationAvailability> readAssociationAvailability(String id) async =>
      associationAvailabilityFromJson(result('availability:$id', {'status': 'SUSPENDED'}));
  Future<List<MembershipHistoryEntry>> membershipHistory(
    String company,
    String membership,
  ) async => [
    membershipHistoryFromJson(result('history:$company:$membership', {'eventType': 'SUSPENDED'})),
  ];
  Future<List<Json>> meetingHistory(String company, String meeting) async =>
      result('meeting:$company:$meeting', [
        {'eventType': 'CREATED'},
      ]);
  Future<CommunityPage<MeasurementUnit>> measurementUnits(
    int page, {
    int pageSize = 20,
    String search = '',
  }) async => result(
    'units:$page:$pageSize',
    CommunityPage([const MeasurementUnit('kg', 'Kg')], 1, page, pageSize),
  );
  Future<CommunityPage<CompanyProfile>> companies(
    String tenant,
    int page,
    String search, {
    String? industryId,
  }) async => result(
    'companies:$tenant:$page:$search',
    CommunityPage(
      [
        const CompanyProfile(companyId: 'OWN', displayName: 'Own'),
        for (var i = 0; i < 12; i++) CompanyProfile(companyId: '$i', displayName: 'Name $i'),
      ],
      13,
      page,
      20,
    ),
  );
  Future<CommunityPage<BusinessNeed>> companyPosts(String tenant, String company, int page) async =>
      result('posts:$tenant:$company:$page', CommunityPage([], 41, page, 20));
  Future<Uint8List> attachment(String company, String id) async {
    files++;
    return result('file:$company:$id', Uint8List.fromList([1, 2]));
  }

  Future<Uint8List> logo(String company) async {
    logos++;
    return result('logo:$company', Uint8List.fromList([3]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Resources with _ResourceResponses implements NetworkingRepository, CompanyRepository {}

class _MembershipResources with _ResourceResponses implements MembershipRepository {}

void main() {
  for (final fail in [false, true]) {
    test('AssociationProfileCubit ${fail ? 'error' : 'loads identity'}', () async {
      final r = _MembershipResources()..fail = fail, c = AssociationProfileCubit(r, 'tenant');
      addTearDown(c.close);
      await c.load();
      expect(c.state.loading, isFalse);
      expect(c.state.failure != null, fail);
      if (!fail) expect(c.state.data?.displayName, 'A');
      expect(r.calls, ['profile:tenant']);
    });
    test('AssociationAvailabilityCubit ${fail ? 'error' : 'loads suspension'}', () async {
      final r = _MembershipResources()..fail = fail, c = AssociationAvailabilityCubit(r, 'tenant');
      addTearDown(c.close);
      await c.load();
      expect(c.state.failure != null, fail);
      if (!fail) expect(c.state.data?.status, 'SUSPENDED');
    });
    test('MembershipHistoryCubit ${fail ? 'error' : 'loads on demand'}', () async {
      final r = _MembershipResources()..fail = fail,
          c = MembershipHistoryCubit(r, 'owner', 'member');
      addTearDown(c.close);
      expect(r.calls, isEmpty);
      expect(c.requested, isFalse);
      await c.load();
      expect(c.requested, isTrue);
      expect(c.state.failure != null, fail);
      if (!fail) expect(c.state.data!.single.eventType, 'SUSPENDED');
    });
    test('MeetingHistoryCubit ${fail ? 'error' : 'loads history'}', () async {
      final r = _Resources()..fail = fail, c = MeetingHistoryCubit(r, 'owner', 'meeting');
      addTearDown(c.close);
      await c.load();
      expect(c.state.failure != null, fail);
      expect(r.calls, ['meeting:owner:meeting']);
    });
    test(
      'MeasurementUnitsCubit ${fail ? 'error' : 'loads the full active catalog once'}',
      () async {
        final r = _Resources()..fail = fail, c = MeasurementUnitsCubit(r);
        addTearDown(c.close);
        await c.load();
        expect(c.state.failure != null, fail);
        expect(r.calls, ['units:1:100']);
        if (!fail) expect(c.state.data!.single.id, 'kg');
      },
    );
    test(
      'DirectoryPreviewCubit ${fail ? 'error' : 'excludes own company and keeps four'}',
      () async {
        final r = _Resources()..fail = fail, c = DirectoryPreviewCubit(r, 'tenant', 'own');
        addTearDown(c.close);
        await c.load();
        expect(c.state.failure != null, fail);
        if (!fail) expect(c.state.data!.map((e) => e.companyId), ['0', '1', '2', '3']);
      },
    );
    test('DirectorySearchCubit ${fail ? 'error' : 'keeps ten search results'}', () async {
      final r = _Resources()..fail = fail, c = DirectorySearchCubit(r, 'tenant');
      addTearDown(c.close);
      expect(c.state.started, isFalse);
      await c.search('query');
      expect(c.state.started, isTrue);
      expect(c.state.failure != null, fail);
      if (!fail) expect(c.state.items.length, 10);
      expect(r.calls, ['companies:tenant:1:query']);
    });
    test('CompanyPostsCubit ${fail ? 'error' : 'requests the selected page'}', () async {
      final r = _Resources()..fail = fail, c = CompanyPostsCubit(r, 'tenant', 'company');
      addTearDown(c.close);
      await c.load(page: 2);
      expect(c.state.page, 2);
      expect(c.state.failure != null, fail);
      expect(r.calls, ['posts:tenant:company:2']);
      if (!fail) expect(c.state.data!.totalCount, 41);
    });
    test('ChatFileCubit ${fail ? 'failure can retry' : 'shares image/download bytes'}', () async {
      final r = _Resources()..fail = fail, c = ChatFileCubit(r, 'owner', 'attachment');
      addTearDown(c.close);
      await c.load();
      expect(c.state.failure != null, fail);
      r.fail = false;
      expect(await c.bytes(), [1, 2]);
      expect(r.files, fail ? 2 : 1);
    });
    test(
      'CompanyLogoCubit ${fail ? 'transient error falls back and retries' : 'shares cached logo'}',
      () async {
        CompanyLogoCache.forget('logo-$fail');
        final r = _Resources()..fail = fail, c = CompanyLogoCubit(r, 'logo-$fail');
        addTearDown(c.close);
        await c.load();
        if (fail) {
          expect(c.state.data, isNull);
        } else {
          expect(c.state.data, [3]);
        }
        r.fail = false;
        await c.load();
        expect(c.state.data, [3]);
        expect(r.logos, fail ? 2 : 1);
      },
    );
  }
}
