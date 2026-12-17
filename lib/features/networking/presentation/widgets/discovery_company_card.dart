import 'connection_invitation.dart';
import '../bloc/connection_request_bloc.dart';
import '../../../../core/bloc/command_bloc.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart' show when;
import 'company_card_headline.dart';
import 'discovery_connection_state_pill.dart';

class DiscoveryCompanyCard extends StatefulWidget {
  const DiscoveryCompanyCard({
    super.key,
    required this.company,
    required this.tenantId,
    required this.onProfileClosed,
  });
  final CompanyProfile company;
  final String tenantId;
  final VoidCallback onProfileClosed;
  @override
  State<DiscoveryCompanyCard> createState() => _DiscoveryCompanyCardState();
}

class _DiscoveryCompanyCardState extends State<DiscoveryCompanyCard> {
  late final ConnectionRequestBloc _bloc = ConnectionRequestBloc(
    context.read<NetworkingRepository>(),
    ownCompanyId(context),
  );
  Timer? _timer;
  void _schedule() {
    _timer?.cancel();
    final retry = widget.company.connection?.retryAt;
    if (retry != null && retry.isAfter(DateTime.now())) {
      _timer = Timer(retry.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(DiscoveryCompanyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bloc.close();
    super.dispose();
  }

  Future<void> connect() async {
    final target = widget.company.companyId;
    final invite = await confirmConnection(context, target: target, tenantId: widget.tenantId);
    if (invite == null || !mounted || widget.company.companyId != target) return;
    final ok = await _bloc.ask(
      ConnectionRequestSendRequested(
        tenant: invite.tenantId,
        target: target,
        reason: invite.reason,
        sourceType: 'DIRECT',
      ),
    );
    if (mounted && (ok || _bloc.state.failure != null)) widget.onProfileClosed();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ConnectionRequestBloc, CommandState<Connection>>(
        bloc: _bloc,
        builder: (context, state) {
          final busy = state.busy;
          final error = state.failure == null ? null : networkingMessage(state.failure!);
          final result = state.result;
          final sent = result == null
              ? null
              : CompanyConnection(
                  connectionId: result.connectionId,
                  status: result.status,
                  isIncoming: result.incomingFor(ownCompanyId(context)),
                  version: result.version,
                  retryAt: result.retryAt,
                );
          final company = widget.company;
          final known = sent ?? company.connection;
          final connection = known == null || known.ended ? null : known;
          Future<void> openProfile() async {
            await context.push(networkingCompanyPath(company.companyId, tenantId: widget.tenantId));
            if (mounted) {
              _bloc.add(const ConnectionRequestResetRequested());
              widget.onProfileClosed();
            }
          }

          // Design D: one row per company; the row opens the profile, the pill connects.
          return InkWell(
            onTap: openProfile,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CompanyAvatar(
                          companyId: company.companyId,
                          name: company.displayName,
                          size: 44,
                        ),
                        const SizedBox(width: 14),
                        CompanyCardHeadline(company: company),
                        const SizedBox(width: 8),
                        if (connection != null)
                          DiscoveryConnectionStatePill(connection: connection)
                        else
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
                            ),
                            onPressed: busy || known?.coolingDown == true ? null : connect,
                            child: busy
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Kết nối'),
                          ),
                      ],
                    ),
                    if (known?.coolingDown == true)
                      Text('Có thể kết nối lúc ${when(known!.retryAt)}'),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: InlineAlert(tone: AlertTone.danger, message: error),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
