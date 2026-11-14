import '../bloc/introduction_action_cubit.dart';
import 'dart:async';
import 'package:bizconnect_mobile/core/widgets/status_tone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/network/json_readers.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../core/widgets/inline_alert.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';

import '../networking_paths.dart';
import '../pages/company_name.dart';

import '../pages/activity_pages_helpers.dart';
import 'activity_introduction_tile_actions.dart';
part 'introduction_tile_card.dart';
part 'introduction_tile_panel.dart';
part 'introduction_tile_content.dart';
part 'introduction_tile_actions.dart';

class ActivityIntroductionTile extends StatefulWidget {
  const ActivityIntroductionTile({
    super.key,
    required this.item,
    required this.companyId,
    required this.tenantId,
  });
  final Json item;
  final String companyId;
  final String tenantId;

  @override
  State<ActivityIntroductionTile> createState() => _IntroductionTileState();
}

class _IntroductionTileState extends State<ActivityIntroductionTile> {
  late final _actions = IntroductionActionCubit(
    context.read<NetworkingRepository>(),
    widget.companyId,
  );
  @override
  void dispose() {
    _actions.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<IntroductionActionCubit, IntroductionActionState>(
        bloc: _actions,
        builder: (context, state) {
          final item = widget.item;
          final own = widget.companyId.toLowerCase();
          final from = textOf(item, 'fromCompanyId');
          final to = textOf(item, 'toCompanyId');
          final recipient = to.toLowerCase() == own;
          final involved = recipient || from.toLowerCase() == own;
          final status = textOf(item, 'status');
          final label = activityIntroductionStatus[status];
          final introducer = textOf(item, 'introducerId');
          final businessIntroducer = textOf(item, 'introducerType') == 'BUSINESS';
          final mine = businessIntroducer && introducer.toLowerCase() == own;
          final introducerName = introducer.toLowerCase() == from.toLowerCase()
              ? item['fromCompanyName']
              : introducer.toLowerCase() == to.toLowerCase()
              ? item['toCompanyName']
              : null;
          final cubit = context.read<PagedCubit<Json>>();
          final small = FilledButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
          );
          final smallOutline = OutlinedButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
          );
          // Design D: who is introduced to whom, its state, by whom and when, the note, the answer.
          return _IntroductionTileCard(
            from: from,
            own: own,
            widget: widget,
            item: item,
            to: to,
            label: label,
            status: status,
            businessIntroducer: businessIntroducer,
            introducer: introducer,
            introducerName: introducerName,
            mine: mine,
            error: state.error,
            recipient: recipient,
            small: small,
            busy: state.busy,

            smallOutline: smallOutline,
            involved: involved,
            onRespond: (accept) =>
                _actions.respond(textOf(item, 'introductionId'), accept, onChanged: cubit.refresh),
            onPressedCallback0: state.busy
                ? null
                : () => _actions.connect(
                    widget.tenantId,
                    recipient ? from : to,
                    textOf(item, 'introductionId'),
                    onConnected: (connection) async {
                      if (context.mounted) {
                        await context.push(networkingConnectionPath(connection.connectionId));
                      }
                    },
                  ),
          );
        },
      );
}
