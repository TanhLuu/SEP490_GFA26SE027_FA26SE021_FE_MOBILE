import '../../../../core/bloc/command_bloc.dart';
import '../bloc/connection_request_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../networking_paths.dart';
import '../networking_identity.dart';

/// Connection request with explicit provenance; B2B validates membership and context.
class ConnectRequestCard extends StatefulWidget {
  const ConnectRequestCard({
    super.key,
    required this.tenantId,
    required this.targetCompanyId,
    required this.sourceType,
    this.sourceRefId,
  });
  final String tenantId;
  final String targetCompanyId;
  final String sourceType;
  final String? sourceRefId;

  @override
  State<ConnectRequestCard> createState() => _ConnectRequestCardState();
}

class _ConnectRequestCardState extends State<ConnectRequestCard> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ConnectionRequestBloc(context.read<NetworkingRepository>(), ownCompanyId(context)),
    child: BlocBuilder<ConnectionRequestBloc, CommandState<Connection>>(
      builder: (context, state) {
        final sent = state.result;
        // Design D: an optional note and one button; once sent, where it stands and a way in.
        return Padding(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (sent != null) ...[
                DListRow(
                  leading: Icon(Icons.check_circle_rounded, color: AppColors.primary),
                  title: sent.status == 'PENDING'
                      ? 'Đã gửi lời mời kết nối.'
                      : 'Hai doanh nghiệp đã có kết nối.',
                  lead: connectionStatusLabels[sent.status] ?? sent.status,
                  leadColor: dStatusColor(sent.status),
                  subtitle: 'Xem kết nối',
                  last: true,
                  onTap: () => context.push(networkingConnectionPath(sent.connectionId)),
                ),
              ] else ...[
                TextField(
                  controller: _reason,
                  maxLength: 4000,
                  maxLines: 3,
                  minLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Lời nhắn (không bắt buộc)',
                    hintText: 'Giới thiệu ngắn về doanh nghiệp và điều bạn muốn trao đổi',
                  ),
                ),
                if (state.failure != null)
                  InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
                const SizedBox(height: AppSpacing.s2),
                LoadingButton(
                  label: 'Gửi lời mời kết nối',
                  loading: state.busy,
                  onPressed: () {
                    context.read<ConnectionRequestBloc>().ask(
                      ConnectionRequestSendRequested(
                        tenant: widget.tenantId,
                        target: widget.targetCompanyId,
                        sourceType: widget.sourceType,
                        sourceRefId: widget.sourceRefId,
                        reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
