import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/community_repository.dart';

import '../bloc/community_blocs.dart';

import '../widgets/community_widgets.dart';

import '../widgets/community_ballot.dart';

class BallotPage extends StatelessWidget {
  const BallotPage({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Biểu quyết',
    child: (context, association) => BlocProvider(
      create: (_) =>
          BallotBloc(context.read<CommunityRepository>(), association.tenantId, sessionId)
            ..add(const BallotLoadRequested()),
      child: CommunityBallot(associationName: association.name),
    ),
  );
}
