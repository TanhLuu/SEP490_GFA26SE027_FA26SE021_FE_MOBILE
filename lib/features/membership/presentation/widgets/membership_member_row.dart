import '../../domain/membership_record.dart';
import 'association_availability_notice.dart';

import '../membership_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_widgets.dart';

import '../bloc/membership_blocs.dart';

class MembershipMemberRow extends StatelessWidget {
  const MembershipMemberRow({
    super.key,
    required this.item,
    required this.invitation,
    required this.state,
  });
  final MembershipRecord item;
  final bool invitation;
  final MembershipListState state;
  @override
  Widget build(BuildContext context) {
    final row = invitation ? item.invitation! : item;
    final status = invitation ? item.effectiveStatus : row.status;
    final id = invitation ? row.invitationId : row.membershipId;
    final writable = !state.busy && !state.loading && !state.reloadRequired && status == 'PENDING';
    final bloc = context.read<MembershipListBloc>();
    return RecordCard(
      title: row.tenantName,
      status: invitation
          ? ({
                  'PENDING': 'Chờ phản hồi',
                  'ACCEPTED': 'Đã chấp nhận',
                  'DECLINED': 'Đã từ chối',
                  'EXPIRED': 'Hết hạn',
                  'CANCELLED': 'Đã hủy',
                }[status] ??
                status)
          : membershipStatusLabels[status] ?? status,
      statusTone: statusToneOf(status),
      children: [
        AssociationAvailabilityNotice(tenantId: row.tenantId),
        RecordFacts(
          row: row.displayValues(),
          fields: invitation
              ? const {'expiresAt': 'Hết hạn', 'createdAt': 'Ngày mời'}
              : const {'packageName': 'Gói hội viên', 'startsAt': 'Bắt đầu', 'endsAt': 'Kết thúc'},
        ),
        if (!invitation)
          OutlinedButton(
            onPressed: () => context.push('/memberships/detail/$id'),
            child: Text(membershipNextSteps[status] ?? 'Xem chi tiết'),
          )
        else ...[
          const Text(
            'Chấp nhận lời mời để gửi yêu cầu gia nhập bằng hồ sơ doanh nghiệp đã được Super Admin duyệt.',
          ),
          FilledButton(
            onPressed: !writable
                ? null
                : () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Chấp nhận lời mời?',
                      message:
                          'Gửi hồ sơ doanh nghiệp đã được Super Admin duyệt tới hiệp hội. Sau khi được chấp nhận, bạn chọn gói và thanh toán.',
                      confirmLabel: 'Chấp nhận và gửi yêu cầu',
                    )) {
                      await bloc.ask(MembershipListRespondRequested(id, true));
                    }
                  },
            child: const Text('Chấp nhận và gửi yêu cầu'),
          ),
          TextButton(
            onPressed: !writable
                ? null
                : () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Từ chối lời mời?',
                      message: 'Lời mời từ ${row.tenantName}.',
                      confirmLabel: 'Từ chối',
                    )) {
                      await bloc.ask(MembershipListRespondRequested(id, false));
                    }
                  },
            child: const Text('Từ chối'),
          ),
        ],
      ],
    );
  }
}
