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

import '../pages/discovery_pages_helpers.dart';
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
  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> connect() async {
    final ok = await _bloc.ask(
      ConnectionRequestSendRequested(
        tenant: widget.tenantId,
        target: widget.company.companyId,
        sourceType: 'DIRECT',
      ),
    );
    if (ok && mounted) widget.onProfileClosed();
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
                );
          final company = widget.company;
          final known = sent ?? company.connection;
          final connection = known == null || reconnectable(known.status) ? null : known;
          Future<void> openProfile() async {
            await context.push(networkingCompanyPath(company.companyId));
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
                            onPressed: busy ? null : connect,
                            child: busy
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Kết nối'),
                          ),
                      ],
                    ),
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
