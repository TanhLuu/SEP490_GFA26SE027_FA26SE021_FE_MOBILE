import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/d_list.dart';
import '../bloc/market_counts_bloc.dart';
import '../networking_paths.dart';

import 'count_badge.dart';
import 'discovery_tool_button.dart';

/// The four tools used most in one row; the rest open from "Thêm".
class NetworkingToolGrid extends StatelessWidget {
  const NetworkingToolGrid({super.key, required this.open});
  final ValueChanged<String> open;

  /// A failed read keeps the count shown before.
  Widget _waiting(String label, int Function(MarketCounts counts) count) =>
      BlocBuilder<MarketCountsBloc, LoadState<MarketCounts>>(
        builder: (context, state) =>
            CountBadge(count: state.data == null ? 0 : count(state.data!), label: label),
      );

  Future<void> _more(BuildContext context) async {
    final path = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DListRow(
              leading: Icon(Icons.chat_bubble_outline, color: AppColors.primary),
              title: 'Trợ lý AI',
              subtitle: 'Hỏi đáp để tìm đối tác và bài đăng',
              onTap: () => Navigator.pop(sheet, networkingAssistantPath),
            ),
            DListRow(
              leading: Icon(Icons.connect_without_contact, color: AppColors.primary),
              title: 'Giới thiệu',
              subtitle: 'Giúp hai doanh nghiệp quen biết kết nối với nhau',
              last: true,
              onTap: () => Navigator.pop(sheet, networkingIntroductionsPath),
            ),
          ],
        ),
      ),
    );
    if (path != null) open(path);
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final button in [
        DiscoveryToolButton(
          icon: Icons.handshake_outlined,
          label: 'Kết nối',
          onTap: () => open(networkingConnectionsPath),
          badge: _waiting(
            'tin nhắn mới hoặc lời mời chờ bạn',
            (counts) => counts.partners + counts.invitations,
          ),
        ),
        DiscoveryToolButton(
          icon: Icons.event_available_outlined,
          label: 'Lịch hẹn',
          onTap: () => open(networkingMeetingsPath),
          badge: _waiting('lịch hẹn chờ bạn xác nhận', (counts) => counts.meetings),
        ),
        DiscoveryToolButton(
          icon: Icons.inventory_2_outlined,
          label: 'Bài của tôi',
          onTap: () => open(networkingMyPostsPath),
        ),
        DiscoveryToolButton(
          icon: Icons.groups_outlined,
          label: 'Danh bạ',
          onTap: () => open(networkingCompaniesPath),
        ),
        DiscoveryToolButton(
          icon: Icons.more_horiz_rounded,
          label: 'Thêm',
          onTap: () => _more(context),
        ),
      ])
        Expanded(child: button),
    ],
  );
}
