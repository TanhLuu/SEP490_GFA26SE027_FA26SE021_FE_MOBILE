import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../bloc/networking_cubits.dart';
import '../networking_identity.dart';

import '../widgets/connection_workspace.dart';

/// Connection detail for participants only (the Backend returns 404 to anyone else).
class ConnectionDetailPage extends StatelessWidget {
  const ConnectionDetailPage({super.key, required this.connectionId, this.openMeeting = false});
  final String connectionId;
  final bool openMeeting;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) => BlocProvider(
      create: (_) => ConnectionDetailCubit(
        context.read<NetworkingRepository>(),
        ownCompanyId(context),
        connectionId,
      )..load(),
      child: BlocBuilder<ConnectionDetailCubit, ConnectionDetailState>(
        builder: (context, state) {
          final detail = state.detail;
          if (detail == null) {
            return Scaffold(
              appBar: dLargeTitleBar('Kết nối'),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.failure != null)
                    FailureNotice(
                      failure: state.failure!,
                      message: networkingMessage(
                        state.failure!,
                        const CommunityCopy(
                          notFound:
                              'Không tìm thấy kết nối, hoặc doanh nghiệp của bạn không tham gia kết nối này.',
                        ),
                      ),
                      onRetry: context.read<ConnectionDetailCubit>().load,
                    ),
                ],
              ),
            );
          }
          return ConnectionWorkspace(
            key: ValueKey(connectionId),
            detail: detail,
            openMeeting: openMeeting,
          );
        },
      ),
    ),
  );
}
