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
    return BlocProvider(
      create: (_) =>
          MeetingProposalBloc(context.read<NetworkingRepository>(), ownCompanyId(context), detail)
            ..add(const MeetingProposalLoadRequested()),
      child: const MeetingProposalForm(),
    );
  }
}
