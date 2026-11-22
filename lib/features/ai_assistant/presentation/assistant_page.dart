export 'assistant_chat_view.dart';
export 'assistant_chat_list.dart';
export 'assistant_chat_actions.dart';
export 'assistant_welcome.dart';
export 'assistant_message_card.dart';
export 'assistant_sources_tile.dart';
import 'package:bizconnect_mobile/features/networking/networking_api.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../domain/assistant_repository.dart';
import 'bloc/assistant_bloc.dart';

import 'assistant_chat_view.dart';

class AssistantPage extends StatelessWidget {
  const AssistantPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Trợ lý AI',
    child: (context, association) {
      final identity = context.read<NetworkingIdentity>();
      return BlocProvider(
        key: ValueKey('${identity.companyId}:${association.tenantId}'),
        create: (_) => AssistantBloc(
          context.read<AssistantRepository>(),
          identity.companyId,
          association.tenantId,
        )..add(AssistantLoadPolicyRequested()),
        child: AssistantChatView(associationName: association.name),
      );
    },
  );
}
