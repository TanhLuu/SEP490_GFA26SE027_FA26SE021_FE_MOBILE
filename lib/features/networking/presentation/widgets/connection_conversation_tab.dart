import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../networking_identity.dart';

import 'connection_conversation_view.dart';

class ConnectionConversationTab extends StatelessWidget {
  const ConnectionConversationTab({super.key, this.postTitle, required this.connection});
  final String? postTitle;
  final Connection connection;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ConversationBloc(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      connection.connectionId,
    )..add(const ConversationLoadRequested()),
    child: ConnectionConversationView(connection: connection, postTitle: postTitle),
  );
}
