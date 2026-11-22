import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/core/bloc/load_bloc.dart';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/company_standing_bloc.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/cached_company_profile_bloc.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_color_bloc.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_logo_bloc.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/join_counts_bloc.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/connection_request_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/post_editor_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/new_recommendations_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/recommendation_explanation_bloc.dart';

class _Api implements ApiClient {
  bool fail = false;
  @override
  Future<dynamic> get(
    String path, {
    Map<String, Object?>? query,
    bool authenticated = false,
    RequestCancellation? cancellation,
  }) async {
    if (fail) throw const AppFailure(FailureCategory.network);
    if (path.endsWith('/colors')) {
      return {'subdomain': 'test', 'logoUrl': 'logo', 'primaryColor': '#126789'};
    }
    if (path.endsWith('/public-profile')) {
      return {
        'company': {'displayName': 'Public company'},
      };
    }
    if (path.endsWith('/membership-applications') || path.endsWith('/membership-invitations')) {
      return {'items': [], 'page': 1, 'total': 4};
    }
    return {
      'company': {'status': 'SUSPENDED', 'statusReason': 'Reason'},
    };
  }

  @override
  Future<Uint8List> download(String path) async {
    if (fail) throw const AppFailure(FailureCategory.network);
    return Uint8List.fromList([1, 2]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Actions implements NetworkingRepository {
  bool fail = false;
  final calls = <String>[];
  T result<T>(String action, T value) {
    calls.add(action);
    if (fail) throw const AppFailure(FailureCategory.network);
    return value;
  }

  static const post = BusinessNeed(
    businessNeedId: 'post',
    companyId: 'company',
    title: 'Title',
    description: 'Text',
    needType: 'BUY',
    status: 'DRAFT',
  );
  @override
  Future<Connection> requestConnection(
    String companyId, {
    required String tenantId,
    required String targetCompanyId,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  }) async => result(
    '$companyId:$tenantId:$targetCompanyId:$sourceType:$sourceRefId:$reason',
    const Connection(
      connectionId: 'connection',
      companyAId: 'company',
      companyBId: 'target',
      requestedByCompanyId: 'company',
      status: 'PENDING',
      version: 1,
    ),
  );
  @override
  Future<BusinessNeed> savePost(String companyId, String? id, Map<String, Object?> input) async =>
      result('save:$companyId:$id:${input['title']}', post);
  @override
  Future<BusinessNeed> transitionPost(String companyId, BusinessNeed post, String action) async =>
      result('transition:$action', post);
  @override
  Future<BusinessNeed> changePostExpiry(String companyId, BusinessNeed post) async =>
      result('expiry', post);
  @override
  Future<int> newRecommendationCount(String company, String tenant) async => result('count', 3);
  @override
  Future<String> explainRecommendation(
    String company,
    String need,
    String tenant,
    String partner,
    String request,
  ) async => result('explain:$company:$need:$tenant:$partner', 'AI text');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final fail in [false, true]) {
    test('AssociationColorBloc ${fail ? 'fallback and retry' : 'branding color'}', () async {
      final api = _Api()..fail = fail,
          c = AssociationColorBloc(ApiMembershipRepository(api), 'color-$fail');
      addTearDown(c.close);
      c.add(LoadRequested());
      await pumpEventQueue();
      expect(c.state.data, fail ? null : '#126789');
      api.fail = false;
      c.add(LoadRequested());
      await pumpEventQueue();
      expect(c.state.data, '#126789');
    });
    test('AssociationLogoBloc ${fail ? 'fallback and retry' : 'logo bytes'}', () async {
      final api = _Api()..fail = fail,
          c = AssociationLogoBloc(ApiMembershipRepository(api), 'mark-$fail');
      addTearDown(c.close);
      c.add(LoadRequested());
      await pumpEventQueue();
      if (fail) {
        expect(c.state.data, isNull);
      } else {
        expect(c.state.data, [1, 2]);
      }
      api.fail = false;
      c.add(LoadRequested());
      await pumpEventQueue();
      expect(c.state.data, [1, 2]);
    });
    test(
      'JoinCountsBloc ${fail ? 'leaves unavailable counts hidden' : 'loads both counts'}',
      () async {
        final api = _Api()..fail = fail,
            c = JoinCountsBloc(ApiMembershipRepository(api), 'company');
        addTearDown(c.close);
        c.add(const JoinCountsLoadRequested());
        await pumpEventQueue();
        expect(c.state.requests, fail ? -1 : 4);
        expect(c.state.invitations, fail ? -1 : 4);
        expect(c.state.failure != null, fail);
      },
    );
    test('CachedCompanyProfileBloc ${fail ? 'error' : 'loads published fields'}', () async {
      final api = _Api()..fail = fail,
          c = CachedCompanyProfileBloc(ApiCompanyRepository(api), 'public-$fail');
      addTearDown(c.close);
      c.add(LoadRequested());
      await pumpEventQueue();
      expect(c.state.failure != null, fail);
      if (!fail) expect(c.state.data?.company.displayName, 'Public company');
    });
    test(
      'CompanyStandingBloc ${fail ? 'unknown standing is an error' : 'reads suspension'}',
      () async {
        final api = _Api()..fail = fail,
            c = CompanyStandingBloc(ApiCompanyRepository(api), 'company');
        addTearDown(c.close);
        c.add(LoadRequested());
        await pumpEventQueue();
        expect(c.state.failure != null, fail);
        if (!fail) {
          expect(c.state.data!.suspended, isTrue);
          expect(c.state.data!.reason, 'Reason');
        }
      },
    );
    test('ConnectionRequestBloc ${fail ? 'error' : 'preserves provenance and reason'}', () async {
      final r = _Actions()..fail = fail, c = ConnectionRequestBloc(r, 'company');
      addTearDown(c.close);
      expect(
        await c.ask(
          ConnectionRequestSendRequested(
            tenant: 'tenant',
            target: 'target',
            sourceType: 'POST',
            sourceRefId: 'post',
            reason: 'Hello',
          ),
        ),
        !fail,
      );
      expect(c.state.failure != null, fail);
      expect(r.calls, ['company:tenant:target:POST:post:Hello']);
      if (!fail) expect(c.state.result!.connectionId, 'connection');
    });
    test('PostEditorBloc ${fail ? 'save error' : 'save and expiry transitions'}', () async {
      final r = _Actions()..fail = fail, c = PostEditorBloc(r, 'company');
      addTearDown(c.close);
      expect(await c.ask(PostEditorSaveRequested(null, {'title': 'Title'})), !fail);
      expect(c.state.failure != null, fail);
      if (!fail) {
        await c.ask(PostEditorTransitionRequested(_Actions.post, 'renew-display'));
        expect(r.calls, ['save:company:null:Title', 'expiry']);
      }
    });
    test(
      'NewRecommendationsBloc ${fail ? 'keeps previous count on failure' : 'loads count'}',
      () async {
        final r = _Actions(), c = NewRecommendationsBloc(r, 'company', 'tenant');
        addTearDown(c.close);
        c.add(const NewRecommendationsReadRequested());
        await pumpEventQueue();
        r.fail = fail;
        c.add(const NewRecommendationsReadRequested());
        await pumpEventQueue();
        expect(c.state.count, 3);
        expect(c.state.failure != null, fail);
      },
    );
    test('RecommendationExplanationBloc ${fail ? 'failure' : 'uses cached result'}', () async {
      final r = _Actions()..fail = fail,
          c = RecommendationExplanationBloc(r, 'company', 'tenant', 'post', 'partner', 'snapshot');
      addTearDown(c.close);
      expect(c.state.loading, isFalse);
      c.add(LoadRequested());
      await pumpEventQueue();
      expect(c.state.failure != null, fail);
      if (!fail) {
        c.add(LoadRequested());
        await pumpEventQueue();
        expect(c.state.data, 'AI text');
        expect(r.calls.length, 1);
      }
    });
  }
}
