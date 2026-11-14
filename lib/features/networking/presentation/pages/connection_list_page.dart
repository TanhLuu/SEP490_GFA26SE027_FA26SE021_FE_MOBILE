export '../widgets/connection_list_workspace.dart';

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_repository.dart';

import '../bloc/connection_workspace_cubit.dart';
import '../networking_identity.dart';

import '../widgets/connection_list_workspace.dart';

class ConnectionListPage extends StatelessWidget {
  const ConnectionListPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ConnectionWorkspaceCubit(context.read<NetworkingRepository>(), ownCompanyId(context))
          ..refresh(),
    child: const ConnectionListWorkspace(),
  );
}
