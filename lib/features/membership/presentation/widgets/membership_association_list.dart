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
/// association as a compact row with a name search, so fifty memberships stay one short page. Tabs
/// split the associations the Company is in from the ones it has left.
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
  String _filter = 'joined';

  /// Left, or ended by the association; every other status is still a membership.
  static bool _left(String status) => status == 'CANCELLED';

  Widget _tabs(List<MembershipRecord> rows) {
    final left = rows.where((row) => _left(row.status)).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ParticipationViewFilter(
        label: 'Lọc hiệp hội',
        value: _filter,
        options: {
          'all': 'Tất cả (${rows.length})',
          'joined': 'Đang tham gia (${rows.length - left})',
          'left': 'Đã rời ($left)',
        },
        onChanged: (value) => setState(() => _filter = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final inTab = [
      for (final row in rows)
        if (_filter == 'all' ||
            (_filter == 'joined' && !_left(row.status)) ||
            (_filter == 'left' && _left(row.status)))
          row,
    ];
    final empty = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(
        _filter == 'left'
            ? 'Chưa rời hiệp hội nào.'
            : _filter == 'joined'
            ? 'Hiện không tham gia hiệp hội nào.'
            : 'Không có hiệp hội phù hợp.',
        style: AppTypography.bodyMedium,
      ),
    );
    final current = context.select((CommunityScopeBloc bloc) => bloc.state.current?.tenantId);
    if (inTab.length <= MembershipAssociationList.cardLimit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tabs(rows),
          if (inTab.isEmpty) empty,
          for (final row in inTab) MembershipAssociationCard(row: row),
        ],
      );
    }
    final featured = inTab.firstWhere(
      (row) => row.tenantId == current,
      orElse: () => inTab.firstWhere((row) => row.status == 'ACTIVE', orElse: () => inTab.first),
    );
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final row in inTab)
        if (query.isEmpty || row.tenantName.toLowerCase().contains(query)) row,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tabs(rows),
        MembershipAssociationCard(row: featured),
        const SizedBox(height: 14),
        _AllAssociationsHeading(total: inTab.length),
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
        if (shown.isEmpty) empty,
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

class _AllAssociationsHeading extends StatelessWidget {
  const _AllAssociationsHeading({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Hiệp hội ($total)',
      style: AppTypography.titleLarge.copyWith(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
    );
  }
}
