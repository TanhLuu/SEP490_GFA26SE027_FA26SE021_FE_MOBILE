import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../bloc/networking_blocs.dart';
import '../networking_identity.dart';

import '../widgets/connection_workspace.dart';

/// Connection detail for participants only (the Backend returns 404 to anyone else).
class ConnectionDetailPage extends StatelessWidget {
  const ConnectionDetailPage({
    super.key,
    this.postTitle,
    required this.connectionId,
    this.openMeeting = false,
  });
  final String? postTitle;
  final String connectionId;
  final bool openMeeting;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeBloc, CommunityScopeState>(
    builder: (context, scope) => BlocProvider(
      create: (_) => ConnectionDetailBloc(
        context.read<NetworkingRepository>(),
        ownCompanyId(context),
        connectionId,
      )..add(ConnectionDetailLoadRequested()),
      child: BlocBuilder<ConnectionDetailBloc, ConnectionDetailState>(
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
                      onRetry: () =>
                          context.read<ConnectionDetailBloc>().add(ConnectionDetailLoadRequested()),
                    ),
                ],
              ),
            );
          }
          return BlocProvider(
            key: ValueKey(connectionId),
            create: (context) => ConversationBloc(
              context.read<NetworkingRepository>(),
              ownCompanyId(context),
              connectionId,
            )..add(const ConversationLoadRequested()),
            child: ConnectionWorkspace(
              detail: detail,
              openMeeting: openMeeting,
              postTitle: postTitle,
            ),
          );
        },
      ),
    ),
  );
}
