import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_cubits.dart';

import '../../domain/networking_models.dart';

class ConnectionConversationViewContent extends StatelessWidget {
  const ConnectionConversationViewContent({
    super.key,
    required this.blockedByMe,
    required this.connection,
    required this.pending,
    required this.incoming,
    required this.detail,
    required this.canRequest,
    required this.tenant,
    required this.transition,
  });

  final bool blockedByMe;
  final Connection connection;
  final bool pending;
  final bool incoming;
  final ConnectionDetailState detail;
  final bool canRequest;
  final String? tenant;

  final Future<void> Function(String) transition;

  @override
  Widget build(BuildContext context) {
    final blockedByMe = this.blockedByMe;
    final connection = this.connection;
    final pending = this.pending;
    final incoming = this.incoming;
    final detail = this.detail;
    final canRequest = this.canRequest;
    final tenant = this.tenant;
    final transition = this.transition;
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
                onPressed: () => context.read<ConnectionDetailCubit>().transition('unblock'),
              ),
            if (canRequest)
              LoadingButton(
                label: 'Gửi lại lời mời',
                loading: detail.busy,
                onPressed: tenant == null ? null : () => transition('request-again'),
              ),
            if (canRequest && tenant == null)
              const Text('Chọn hiệp hội đang tham gia để gửi lời mời mới.'),
            if (pending && incoming) ...[
              LoadingButton(
                label: 'Chấp nhận kết nối',
                loading: detail.busy,
                onPressed: () => transition('accept'),
              ),
              TextButton(
                onPressed: detail.busy ? null : () => transition('decline'),
                child: const Text('Bỏ qua'),
              ),
            ],
            if (pending && !incoming)
              TextButton(
                onPressed: detail.busy ? null : () => transition('withdraw'),
                child: const Text('Rút lời mời'),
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
        ? 'Bạn đã chặn doanh nghiệp này. Bỏ chặn sẽ kết thúc kết nối; tin nhắn cũ vẫn được giữ.'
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
