import 'connection_invitation.dart';
import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/company_connection.dart';
import '../../domain/introduction.dart';
import '../../domain/networking_repository.dart';
import '../bloc/introduction_action_bloc.dart';
import '../networking_paths.dart';
import 'introduction_answer_buttons.dart';
import 'introduction_introducer.dart';
import 'introduction_parties.dart';

/// Design D: who is introduced to whom, its state, by whom and when, the note, the answer.
class ActivityIntroductionTile extends StatefulWidget {
  const ActivityIntroductionTile({
    super.key,
    required this.introduction,
    required this.companyId,
    required this.tenantId,
  });
  final Introduction introduction;
  final String companyId;
  final String tenantId;

  @override
  State<ActivityIntroductionTile> createState() => _IntroductionTileState();
}

class _IntroductionTileState extends State<ActivityIntroductionTile> {
  late final _actions = IntroductionActionBloc(
    context.read<NetworkingRepository>(),
    widget.companyId,
  );

  @override
  void dispose() {
    _actions.close();
    super.dispose();
  }

  Future<void> _respond(bool accept) => _actions.ask(
    IntroductionActionRespondRequested(
      widget.introduction.introductionId,
      accept,
      onChanged: () => context.read<PagedBloc<Introduction>>().ask(PageRefreshRequested()),
    ),
  );

  /// The connection the two companies already have, when they are connected.
  Future<CompanyConnection?> _connected(String target) async {
    try {
      final partner = await findPartner(context, companyId: target, tenantId: widget.tenantId);
      final connection = partner.company.connection;
      return connection?.status == 'CONNECTED' ? connection : null;
    } catch (_) {
      // The invitation dialog reads the partner again and says what went wrong.
      return null;
    }
  }

  bool _checking = false;

  Future<void> _connect() async {
    if (_checking) return;
    final item = widget.introduction;
    final target = item.isRecipient(widget.companyId) ? item.fromCompanyId : item.toCompanyId;
    setState(() => _checking = true);
    final existing = await _connected(target);
    if (!mounted) return;
    setState(() => _checking = false);
    if (item.introductionId != widget.introduction.introductionId) return;
    if (existing != null) {
      await context.push(networkingConnectionPath(existing.connectionId));
      return;
    }
    // An introduction names no association: any one the two companies share will do.
    final invite = await confirmConnection(context, target: target, tenantId: widget.tenantId);
    if (invite == null || !mounted || item.introductionId != widget.introduction.introductionId) {
      return;
    }
    await _actions.ask(
      IntroductionActionConnectRequested(
        invite.tenantId,
        target,
        item.introductionId,
        reason: invite.reason,
        onConnected: (connection) async {
          if (mounted) await context.push(networkingConnectionPath(connection.connectionId));
        },
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<IntroductionActionBloc, IntroductionActionState>(
    bloc: _actions,
    builder: (context, state) {
      final item = widget.introduction;
      final own = widget.companyId;
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              IntroductionParties(introduction: item, companyId: own, tenantId: widget.tenantId),
              IntroductionIntroducer(introduction: item, companyId: own, tenantId: widget.tenantId),
              Text(when(item.createdAt), style: AppTypography.caption),
              if (item.message.isNotEmpty)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: const BorderRadius.all(Radius.circular(14)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(item.message, style: AppTypography.bodyMedium),
                  ),
                ),
              if (state.error != null) InlineAlert(tone: AlertTone.danger, message: state.error!),
              if (item.isRecipient(own) && item.status == 'SENT')
                IntroductionAnswerButtons(busy: state.busy, onRespond: _respond),
              if (item.involves(own) && item.status == 'ACCEPTED')
                OutlinedButton(
                  style: introductionOutlineButtonStyle(),
                  onPressed: state.busy || _checking ? null : _connect,
                  child: const Text('Kết nối'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
