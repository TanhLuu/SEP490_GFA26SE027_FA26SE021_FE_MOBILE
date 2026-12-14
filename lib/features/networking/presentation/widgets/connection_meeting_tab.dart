import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../networking_paths.dart';
import '../networking_identity.dart';

import 'meeting_proposal_form.dart';

class ConnectionMeetingTab extends StatelessWidget {
  const ConnectionMeetingTab({super.key, required this.detail});
  final ConnectionDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.connection.status != 'CONNECTED') {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          const Text('Chỉ đặt lịch hẹn khi hai doanh nghiệp đang kết nối.'),
          TextButton(
            onPressed: () => context.push(networkingMeetingsPath),
            child: const Text('Xem tất cả lịch hẹn'),
          ),
        ],
      );
    }
    final scope = context.watch<CommunityScopeBloc>().state;
    final choices = {
      for (final a in scope.associations)
        if (a.communityAvailable &&
            a.membershipStatus == 'ACTIVE' &&
            detail.connection.tenantIds.contains(a.tenantId))
          a.tenantId: a.name,
    };
    if (choices.isEmpty) {
      return Center(
        child: scope.loading
            ? const CircularProgressIndicator()
            : Text(
                scope.failure == null
                    ? 'Không có hiệp hội đang hoạt động phù hợp với kết nối này.'
                    : 'Chưa tải được danh sách hiệp hội.',
              ),
      );
    }
    return BlocProvider(
      create: (_) =>
          MeetingProposalBloc(context.read<NetworkingRepository>(), ownCompanyId(context), detail),
      child: MeetingProposalForm(choices: choices, preferred: scope.current?.tenantId),
    );
  }
}
