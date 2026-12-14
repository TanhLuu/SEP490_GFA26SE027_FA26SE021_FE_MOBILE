import 'dart:async';
import 'package:bizconnect_mobile/features/community/community_api.dart' show when;
import 'existing_connection_button.dart';
import '../../../../core/bloc/command_bloc.dart';
import '../bloc/connection_request_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_identity.dart';

/// Connection request with explicit provenance; B2B validates membership and context.
class ConnectRequestCard extends StatefulWidget {
  const ConnectRequestCard({
    super.key,
    required this.tenantId,
    required this.targetCompanyId,
    required this.sourceType,
    this.sourceRefId,
    required this.connection,
    required this.reload,
    this.postTitle,
  });
  final CompanyConnection? connection;
  final VoidCallback reload;
  final String? postTitle;
  final String tenantId;
  final String targetCompanyId;
  final String sourceType;
  final String? sourceRefId;

  @override
  State<ConnectRequestCard> createState() => _ConnectRequestCardState();
}

class _ConnectRequestCardState extends State<ConnectRequestCard> {
  final _reason = TextEditingController();

  Timer? _timer;
  void _schedule() {
    _timer?.cancel();
    final next = widget.connection?.retryAt;
    if (next != null && next.isAfter(DateTime.now())) {
      _timer = Timer(next.difference(DateTime.now()), () {
        if (mounted) widget.reload();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(ConnectRequestCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.connection != widget.connection) _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ConnectionRequestBloc(context.read<NetworkingRepository>(), ownCompanyId(context)),
    child: BlocConsumer<ConnectionRequestBloc, CommandState<Connection>>(
      listener: (context, state) {
        if (state.result != null ||
            state.failure?.code == 'CONNECTION_VERSION_CONFLICT' ||
            state.failure?.code == 'CONNECTION_PAIR_ALREADY_PENDING' ||
            state.failure?.code == 'CONNECTION_RETRY_COOLDOWN') {
          _reason.clear();
          widget.reload();
        }
      },
      builder: (context, state) {
        final current = widget.connection;
        final bloc = context.read<ConnectionRequestBloc>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.failure != null)
              InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
            if (current != null && !current.ended)
              ExistingConnectionButton(
                connection: current,
                postTitle: widget.postTitle,
                reload: widget.reload,
                respond: state.busy
                    ? null
                    : (command) => bloc.ask(ConnectionRespondRequested(current, command)),
              )
            else if (current?.coolingDown == true)
              Text('Có thể gửi lại lời mời lúc ${when(current!.retryAt)}')
            else ...[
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
              const SizedBox(height: AppSpacing.s2),
              LoadingButton(
                label: current == null ? 'Gửi lời mời kết nối' : 'Gửi lại lời mời',
                loading: state.busy,
                onPressed: () => bloc.ask(
                  ConnectionRequestSendRequested(
                    tenant: widget.tenantId,
                    target: widget.targetCompanyId,
                    sourceType: widget.sourceType,
                    sourceRefId: widget.sourceRefId,
                    reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}
