import 'package:bizconnect_mobile/features/community/community_api.dart' show when;
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_blocs.dart';

import '../../domain/networking_models.dart';

class ConversationFooter extends StatelessWidget {
  const ConversationFooter({
    super.key,
    required this.blockedByMe,
    required this.connection,
    required this.pending,
    required this.incoming,
    required this.detail,
    required this.canRequest,
    required this.invite,
    required this.transition,
  });

  final bool blockedByMe;
  final Connection connection;
  final bool pending;
  final bool incoming;
  final ConnectionDetailState detail;
  final bool canRequest;
  final Future<void> Function() invite;
  final Future<void> Function(String) transition;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            _AvailabilityMessage(
              blockedByMe: blockedByMe,
              status: connection.status,
              pending: pending,
              incoming: incoming,
            ),
            if (detail.actionFailure != null)
              InlineAlert(
                tone: AlertTone.danger,
                message: networkingMessage(detail.actionFailure!),
              ),
            if (blockedByMe)
              LoadingButton(
                label: 'Bỏ chặn',
                loading: detail.busy,
                onPressed: () => context.read<ConnectionDetailBloc>().add(
                  ConnectionDetailTransitionRequested('unblock'),
                ),
              ),
            if (canRequest && connection.coolingDown)
              Text('Có thể kết nối lúc ${when(connection.retryAt)}'),
            if (canRequest)
              LoadingButton(
                label: 'Kết nối',
                loading: detail.busy,
                onPressed: connection.coolingDown ? null : invite,
              ),
            if (pending && incoming) ...[
              LoadingButton(
                label: 'Chấp nhận kết nối',
                loading: detail.busy,
                onPressed: () => transition('accept'),
              ),
              TextButton(
                onPressed: detail.busy ? null : () => transition('decline'),
                child: const Text('Từ chối'),
              ),
            ],
            if (pending && !incoming)
              TextButton(
                onPressed: detail.busy ? null : () => transition('withdraw'),
                child: const Text('Thu hồi lời mời'),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityMessage extends StatelessWidget {
  const _AvailabilityMessage({
    required this.blockedByMe,
    required this.status,
    required this.pending,
    required this.incoming,
  });
  final bool blockedByMe, pending, incoming;
  final String status;
  @override
  Widget build(BuildContext context) => Text(
    blockedByMe
        ? 'Bạn đã chặn doanh nghiệp này. Tin nhắn cũ vẫn được giữ. Sau khi bỏ chặn, cả hai bên cần chờ 15 phút để gửi lời mời mới.'
        : status == 'CLOSED'
        ? 'Kết nối đã kết thúc. Gửi lời mời mới và chờ đối tác chấp nhận để nhắn tiếp.'
        : pending
        ? incoming
              ? 'Bạn nhận được lời mời kết nối. Chấp nhận để tiếp tục nhắn tin.'
              : 'Đã gửi lời mời. Bạn có thể nhắn tiếp sau khi đối tác chấp nhận.'
        : 'Hiện không thể gửi tin nhắn cho doanh nghiệp này.',
    textAlign: TextAlign.center,
    style: AppTypography.bodyMedium.copyWith(fontSize: 14),
  );
}
