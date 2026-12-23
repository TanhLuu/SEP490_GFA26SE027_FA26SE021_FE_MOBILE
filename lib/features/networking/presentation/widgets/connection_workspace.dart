import 'package:bizconnect_mobile/features/company/company_api.dart';
import '../../../../core/widgets/scrollable_modal_content.dart';

import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import '../../../../app/theme/app_colors.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../networking_identity.dart';
import '../pages/company_name.dart';

import 'connection_meeting_tab.dart';
import 'connection_overview.dart';
import 'connection_conversation_view.dart';

class ConnectionWorkspace extends StatefulWidget {
  const ConnectionWorkspace({
    super.key,
    this.postTitle,
    required this.detail,
    required this.openMeeting,
  });
  final String? postTitle;
  final ConnectionDetail detail;
  final bool openMeeting;
  @override
  State<ConnectionWorkspace> createState() => _ConnectionWorkspaceState();
}

class _ConnectionWorkspaceState extends State<ConnectionWorkspace> {
  @override
  void initState() {
    super.initState();
    if (widget.openMeeting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showDetails(meeting: true);
      });
    }
  }

  void _showDetails({bool meeting = false}) {
    final bloc = context.read<ConnectionDetailBloc>();
    final conversation = context.read<ConversationBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Dragging a sheet down skips the question about a form filled in halfway.
      enableDrag: !meeting,
      showDragHandle: !meeting,
      builder: (sheetContext) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: bloc),
          BlocProvider.value(value: conversation),
        ],
        child: ScrollableModalContent(
          heightFactor: .85,
          header: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    meeting ? 'Đặt lịch hẹn' : 'Thông tin kết nối',
                    style: AppTypography.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.maybePop(sheetContext),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ],
          body: BlocBuilder<ConnectionDetailBloc, ConnectionDetailState>(
            builder: (context, state) {
              if (state.detail == null) return const SizedBox.shrink();
              return meeting
                  ? ConnectionMeetingTab(detail: state.detail!)
                  : ConnectionOverview(state: state);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connection = widget.detail.connection;
    final own = ownCompanyId(context);
    final tenant = context.watch<CommunityScopeBloc>().state.current?.tenantId ?? '';
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: _showDetails,
          borderRadius: AppRadius.lg,
          child: Row(
            children: [
              CompanyAvatar(
                companyId: connection.counterpartOf(own),
                name: connection.counterpartName(own) ?? '',
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySemiBold.copyWith(fontSize: 16),
                      child: CompanyName(
                        tenantId: tenant,
                        companyId: connection.counterpartOf(own),
                        name: connection.counterpartName(own),
                      ),
                    ),
                    Text(
                      connectionStatusLabels[connection.status] ?? connection.status,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        color: connection.status == 'CONNECTED'
                            ? AppColors.primary
                            : dStatusColor(connection.status),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (connection.status == 'CONNECTED')
            IconButton(
              tooltip: 'Đặt lịch hẹn',
              icon: const Icon(Icons.event_available_outlined),
              onPressed: () => _showDetails(meeting: true),
            ),
          IconButton(
            tooltip: 'Thông tin kết nối',
            icon: const Icon(Icons.info_outline),
            onPressed: _showDetails,
          ),
        ],
      ),
      body: ConnectionConversationView(connection: connection, postTitle: widget.postTitle),
    );
  }
}
