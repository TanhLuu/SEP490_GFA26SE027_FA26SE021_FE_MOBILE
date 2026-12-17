import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_repository.dart';
import '../bloc/connection_detail_bloc.dart';

typedef Invitation = ({String tenantId, String? reason});

String? invitationWarning(CompanyConnection? current) {
  if (current == null) return null;
  if (current.coolingDown) return 'Có thể kết nối lúc ${when(current.retryAt)}.';
  if (current.ended) return null;
  return switch (current.status) {
    'CONNECTED' => 'Hai doanh nghiệp đã kết nối.',
    'PENDING' =>
      current.isIncoming
          ? 'Đối tác đã gửi lời mời. Hãy mở mục Kết nối để phản hồi.'
          : 'Đã gửi lời mời. Vui lòng chờ đối tác phản hồi.',
    _ => 'Hiện không thể kết nối với doanh nghiệp này.',
  };
}

Future<Invitation?> confirmConnection(
  BuildContext context, {
  required String target,
  required String tenantId,
  bool fixedSource = false,
}) {
  final associations = context.read<CommunityScopeBloc>().state.associations;
  final profile = context.read<NetworkingRepository>().company(tenantId, target);
  return showDialog<Invitation>(
    context: context,
    builder: (context) => FutureBuilder<CompanyProfile>(
      future: profile,
      builder: (context, snapshot) {
        final company = snapshot.data;
        if (company == null && !snapshot.hasError) {
          return const Center(child: CircularProgressIndicator());
        }
        // A post or introduction must keep the association that owns its source.
        final shared = fixedSource ? [tenantId] : company?.sharedTenantIds ?? [tenantId];
        final choices = {
          for (final a in associations)
            if (a.communityAvailable &&
                a.membershipStatus == 'ACTIVE' &&
                shared.contains(a.tenantId))
              a.tenantId: a.name,
        };
        final warning = snapshot.hasError
            ? networkingMessage(communityFailure(snapshot.error!))
            : invitationWarning(company?.connection);
        if (warning != null || choices.isEmpty) {
          return AlertDialog(
            title: const Text('Kết nối'),
            content: Text(warning ?? 'Không có hiệp hội chung đang hoạt động.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
            ],
          );
        }
        return InvitationDialog(name: company!.displayName, choices: choices, preferred: tenantId);
      },
    ),
  );
}

class InvitationDialog extends StatefulWidget {
  const InvitationDialog({
    super.key,
    required this.name,
    required this.choices,
    required this.preferred,
  });
  final String name;
  final Map<String, String> choices;
  final String preferred;

  @override
  State<InvitationDialog> createState() => _InvitationDialogState();
}

class _InvitationDialogState extends State<InvitationDialog> {
  late String tenant = widget.choices.containsKey(widget.preferred)
      ? widget.preferred
      : widget.choices.keys.first;
  String reason = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Gửi lời mời kết nối'),
    content: SizedBox(
      width: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(widget.name, style: Theme.of(context).textTheme.titleMedium),
          if (widget.choices.length == 1)
            Text(widget.choices.values.first)
          else
            DropdownButtonFormField<String>(
              initialValue: tenant,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Hiệp hội sử dụng lượt kết nối'),
              items: [
                for (final entry in widget.choices.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) tenant = value;
              },
            ),
          TextField(
            maxLength: 4000,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Lời nhắn (không bắt buộc)'),
            onChanged: (value) => reason = value.trim(),
          ),
          const Text('Gửi thành công sẽ sử dụng 1 lượt kết nối của gói hội viên.'),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
      FilledButton(
        onPressed: () => Navigator.pop<Invitation>(context, (
          tenantId: tenant,
          reason: reason.isEmpty ? null : reason,
        )),
        child: const Text('Gửi lời mời'),
      ),
    ],
  );
}

Future<void> invitePartner(BuildContext context, Connection connection, String own) async {
  final scope = context.read<CommunityScopeBloc>().state;
  final shared = connection.sharedTenantIds ?? connection.tenantIds;
  final choices = scope.associations
      .where(
        (a) =>
            a.communityAvailable && a.membershipStatus == 'ACTIVE' && shared.contains(a.tenantId),
      )
      .map((a) => a.tenantId);
  if (choices.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Không có hiệp hội chung đang hoạt động.')));
    return;
  }
  final current = scope.current?.tenantId;
  final invite = await confirmConnection(
    context,
    target: connection.counterpartOf(own),
    tenantId: current != null && choices.contains(current) ? current : choices.first,
  );
  if (invite == null || !context.mounted) return;
  final bloc = context.read<ConnectionDetailBloc>();
  if (bloc.state.detail?.connection.version != connection.version) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trạng thái kết nối đã thay đổi. Vui lòng kiểm tra lại.')),
    );
    return;
  }
  await bloc.ask(
    ConnectionDetailTransitionRequested(
      'request',
      tenantId: invite.tenantId,
      reason: invite.reason,
    ),
  );
}
