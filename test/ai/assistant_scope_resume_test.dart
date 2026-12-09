import 'dart:async';

import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/ai_assistant/domain/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_page.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/business_association_bar.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_identity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'assistant_test.dart' show FakeAssistant;

class _Associations implements CommunityRepository {
  Completer<List<CommunityAssociation>>? pending;
  final items = const [
    CommunityAssociation(tenantId: 'tenant', name: 'Hiệp hội', membershipStatus: 'ACTIVE'),
  ];
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async =>
      pending == null ? items : await pending!.future;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('association refresh on resume keeps the actual assistant page and its bloc', (
    tester,
  ) async {
    final associations = _Associations();
    final scope = CommunityScopeBloc(associations, 'company')..add(CommunityScopeLoadRequested());
    addTearDown(() => scope.close().ignore());
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AssistantRepository>.value(value: FakeAssistant()),
          RepositoryProvider.value(
            value: const NetworkingIdentity(companyId: 'company', accountId: 'account'),
          ),
        ],
        child: BlocProvider.value(
          value: scope,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Column(
                children: [
                  BusinessAssociationBar(location: '/assistant', compact: true),
                  Expanded(child: AssistantPage()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chat = find.byType(AssistantChatView);
    final bloc = tester.element(chat).read<AssistantBloc>();
    final composer = find.byKey(const ValueKey('assistant-composer'));
    await tester.enterText(composer, 'Tóm tắt tài liệu');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    await tester.pumpAndSettle();
    final messages = bloc.state.messages;
    await tester.enterText(composer, 'Bản nháp tiếp theo');
    associations.pending = Completer<List<CommunityAssociation>>();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(scope.state.loading, isTrue);
    expect(tester.element(chat).read<AssistantBloc>(), same(bloc));
    associations.pending!.complete(associations.items);
    await tester.pumpAndSettle();
    expect(tester.element(chat).read<AssistantBloc>(), same(bloc));
    expect(bloc.state.messages, same(messages));
    expect(tester.widget<TextField>(composer).controller!.text, 'Bản nháp tiếp theo');
  });
}
