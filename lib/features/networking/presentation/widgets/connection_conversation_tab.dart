import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_identity.dart';

import 'connection_conversation_view.dart';

class ConnectionConversationTab extends StatelessWidget {
  const ConnectionConversationTab({super.key, required this.connection});
  final Connection connection;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ConversationCubit(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      connection.connectionId,
    )..load(),
    child: ConnectionConversationView(connection: connection),
  );
}
