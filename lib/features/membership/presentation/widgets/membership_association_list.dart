import '../../domain/membership_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'membership_association_card.dart';
import 'membership_association_row.dart';

/// The memberships: a few as full cards; many as one card for the association in view, then every
/// association as a compact row with a name search and a status filter, so fifty memberships stay
/// one short page.
class MembershipAssociationList extends StatefulWidget {
  const MembershipAssociationList({super.key, required this.rows, required this.total});
  final List<MembershipRecord> rows;
  final int total;

  /// Up to this many memberships are shown as full cards.
  static const cardLimit = 3;

  @override
  State<MembershipAssociationList> createState() => _AssociationListState();
}

class _AssociationListState extends State<MembershipAssociationList> {
  String _query = '';
  String _filter = 'all';

  static bool _needsAction(String status) => status != 'ACTIVE';

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.length <= MembershipAssociationList.cardLimit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final row in rows) MembershipAssociationCard(row: row)],
      );
    }
    final current = context.select((CommunityScopeCubit cubit) => cubit.state.current?.tenantId);
    final featured = rows.firstWhere(
      (row) => row.tenantId == current,
      orElse: () => rows.firstWhere((row) => row.status == 'ACTIVE', orElse: () => rows.first),
    );
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final row in rows)
        if ((query.isEmpty || row.tenantName.toLowerCase().contains(query)) &&
            (_filter == 'all' ||
                (_filter == 'active' && row.status == 'ACTIVE') ||
                (_filter == 'action' && _needsAction(row.status))))
          row,
    ];
    final waiting = rows.where((row) => _needsAction(row.status)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MembershipAssociationCard(row: featured),
        const SizedBox(height: 14),
        _AssociationListContent(widget: widget),
        const SizedBox(height: 12),
        TextField(
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Tìm theo tên hiệp hội',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AppColors.subtle,
            enabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.md,
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ParticipationViewFilter(
          label: 'Lọc hiệp hội',
          value: _filter,
          options: {
            'all': 'Tất cả',
            'active': 'Đang hoạt động',
            'action': waiting == 0 ? 'Cần xử lý' : 'Cần xử lý ($waiting)',
          },
          onChanged: (value) => setState(() => _filter = value),
        ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text('Không có hiệp hội phù hợp.', style: AppTypography.bodyMedium),
          ),
        for (final (index, row) in shown.indexed)
          MembershipAssociationRow(row: row, last: index == shown.length - 1),
        if (rows.length < widget.total)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Đang hiện ${rows.length}/${widget.total} hiệp hội; tải thêm để tìm trong tất cả.',
              style: AppTypography.caption,
            ),
          ),
      ],
    );
  }
}

class _AssociationListContent extends StatelessWidget {
  const _AssociationListContent({required this.widget});

  final MembershipAssociationList widget;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final widget = this.widget;
    return Text(
      'Tất cả hiệp hội (${widget.total})',
      style: AppTypography.titleLarge.copyWith(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
    );
  }
}
