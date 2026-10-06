import '../workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import 'membership_page.dart';

const offerFields = [
  RecordField('title', 'Tiêu đề', required: true, maxLength: 200),
  RecordField(
    'description',
    'Nội dung',
    required: true,
    maxLength: 16000,
    kind: FieldKind.multiline,
  ),
  RecordField('validFrom', 'Bắt đầu (ISO 8601)', kind: FieldKind.instant),
  RecordField('validTo', 'Kết thúc (ISO 8601)', kind: FieldKind.instant),
];

class MemberDetailPage extends StatelessWidget {
  const MemberDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MemberDetailCubit(context.read<MembershipRepository>(), ownerCompanyId(context), id)
          ..load(),
    child: const _DetailView(),
  );
}

class _DetailView extends StatelessWidget {
  const _DetailView();
  @override
  Widget build(BuildContext context) => BlocBuilder<MemberDetailCubit, MemberDetailState>(
    builder: (context, state) {
      final cubit = context.read<MemberDetailCubit>();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết hội viên'),
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.member != null) ...[
              RecordCard(
                title: 'Hội viên ${cubit.id}',
                status: textOf(state.member!, 'status'),
                children: [
                  RecordFacts(
                    row: state.member!,
                    fields: const {
                      'tenantId': 'Hiệp hội',
                      'tierId': 'Hạng',
                      'startsAt': 'Bắt đầu',
                      'endsAt': 'Kết thúc',
                      'activatedAt': 'Kích hoạt',
                    },
                  ),
                  if (state.member!['status'] == 'PENDING_FEE')
                    const Text('Đang chờ phí. Trạng thái hội viên chỉ đổi khi hệ thống xác nhận.'),
                  if (state.member!['billingInvoiceId'] != null)
                    FilledButton(
                      onPressed: () => context.push('/payments/membership/${cubit.id}'),
                      child: const Text('Xem khoản phí / thanh toán'),
                    ),
                ],
              ),
              _Changes(state: state),
              RecordCard(
                title: 'Liên hệ hội viên',
                children: [
                  if (state.contacts.isEmpty) const Text('Chưa có liên hệ.'),
                  for (final contact in state.contacts)
                    RecordFacts(
                      row: contact,
                      fields: const {
                        'fullName': 'Họ tên',
                        'positionTitle': 'Chức danh',
                        'email': 'Email',
                        'phone': 'Điện thoại',
                      },
                    ),
                ],
              ),
              _Offers(state: state),
            ],
          ],
        ),
      );
    },
  );
}

class _Changes extends StatelessWidget {
  const _Changes({required this.state});
  final MemberDetailState state;
  Future<void> _create(BuildContext context) async {
    final cubit = context.read<MemberDetailCubit>();
    final member = state.member!;
    final canTier = state.active && member['billingInvoiceId'] == null;
    final choices = {
      if (canTier) 'UPGRADE_TIER': 'Nâng hạng',
      if (canTier) 'DOWNGRADE_TIER': 'Hạ hạng',
      if (const ['ACTIVE', 'SUSPENDED', 'EXPIRED'].contains(member['status']))
        'LEAVE_ASSOCIATION': 'Rời hiệp hội',
      if (const ['SUSPENDED', 'EXPIRED'].contains(member['status'])) 'REACTIVATE': 'Khôi phục',
    };
    final selected = await showRecordForm(
      context,
      title: 'Yêu cầu thay đổi',
      fields: [RecordField('requestType', 'Loại yêu cầu', required: true, options: choices)],
    );
    if (selected == null || !context.mounted) return;
    final isTier = const ['UPGRADE_TIER', 'DOWNGRADE_TIER'].contains(selected['requestType']);
    final fields = await showRecordForm(
      context,
      title: 'Nội dung yêu cầu',
      fields: [
        if (isTier)
          const RecordField(
            'requestedTierId',
            'Mã hạng mới',
            required: true,
            kind: FieldKind.reference,
          ),
        const RecordField(
          'reason',
          'Lý do',
          required: true,
          maxLength: 2000,
          kind: FieldKind.multiline,
        ),
      ],
      note: isTier
          ? 'Chỉ đổi hạng miễn phí sang miễn phí được hỗ trợ. Hiệp hội sẽ kiểm tra quy tắc phí; yêu cầu có thể chưa được thực hiện.'
          : null,
    );
    if (fields != null) {
      await cubit.createChange({
        ...selected,
        ...fields,
        'requestedTierId': fields['requestedTierId'],
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MemberDetailCubit>();
    final status = state.member!['status'];
    return RecordCard(
      title: 'Yêu cầu thay đổi',
      children: [
        if (state.member!['billingInvoiceId'] != null)
          const Text(
            'Đổi hạng có phí chưa khả dụng; chưa có hợp đồng tính lại phí / phân bổ theo thời gian.',
          ),
        if (state.writable &&
            const ['ACTIVE', 'SUSPENDED', 'EXPIRED'].contains(status) &&
            !state.changes.any((r) => r['status'] == 'PENDING'))
          OutlinedButton(onPressed: () => _create(context), child: const Text('Tạo yêu cầu')),
        if (state.changes.isEmpty) const Text('Chưa có yêu cầu thay đổi.'),
        for (final change in state.changes)
          RecordCard(
            title: textOf(change, 'requestType'),
            status: textOf(change, 'status'),
            children: [
              RecordFacts(
                row: change,
                fields: const {
                  'reason': 'Lý do',
                  'requestedTierId': 'Hạng đề xuất',
                  'createdAt': 'Ngày tạo',
                  'reviewedAt': 'Ngày xét duyệt',
                },
              ),
              if (state.writable && change['status'] == 'PENDING')
                TextButton(
                  onPressed: () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Hủy yêu cầu?',
                      message: 'Yêu cầu ${textOf(change, 'changeRequestId')} sẽ bị hủy.',
                      confirmLabel: 'Hủy yêu cầu',
                    )) {
                      await cubit.cancelChange(textOf(change, 'changeRequestId'));
                    }
                  },
                  child: const Text('Hủy yêu cầu'),
                ),
            ],
          ),
        if (state.changePage * 20 < state.changeTotal)
          TextButton(
            onPressed: state.writable ? () => cubit.more(false) : null,
            child: const Text('Tải thêm yêu cầu'),
          ),
      ],
    );
  }
}

class _Offers extends StatelessWidget {
  const _Offers({required this.state});
  final MemberDetailState state;
  Future<void> _edit(BuildContext context, Json? offer) async {
    final cubit = context.read<MemberDetailCubit>();
    final fields = await showRecordForm(
      context,
      title: 'Ưu đãi hội viên',
      fields: offerFields,
      initial: offer ?? {},
    );
    if (fields != null) {
      await cubit.saveOffer(offer == null ? null : textOf(offer, 'memberOfferId'), fields);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MemberDetailCubit>();
    return RecordCard(
      title: 'Ưu đãi hội viên',
      children: [
        if (state.writable && state.active)
          FilledButton(onPressed: () => _edit(context, null), child: const Text('Tạo ưu đãi')),
        if (state.offers.isEmpty) const Text('Chưa có ưu đãi.'),
        for (final view in state.offers)
          _OfferCard(view: view, state: state, edit: (offer) => _edit(context, offer)),
        if (state.offerPage * 20 < state.offerTotal)
          TextButton(
            onPressed: state.writable ? () => cubit.more(true) : null,
            child: const Text('Tải thêm ưu đãi'),
          ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.view, required this.state, required this.edit});
  final Json view;
  final MemberDetailState state;
  final void Function(Json) edit;
  @override
  Widget build(BuildContext context) {
    final offer = jsonObject(view['offer']);
    final cubit = context.read<MemberDetailCubit>();
    final id = textOf(offer, 'memberOfferId');
    final editable =
        state.writable && state.active && const ['DRAFT', 'ACTIVE'].contains(offer['status']);
    final end = DateTime.tryParse(textOf(offer, 'validTo'));
    final ended = end != null && !end.isAfter(DateTime.now());
    return RecordCard(
      title: textOf(offer, 'title'),
      status: textOf(offer, 'status'),
      subtitle: view['effectivelyVisible'] == true ? 'Đang hiển thị' : 'Chưa hiển thị',
      children: [
        RecordFacts(
          row: offer,
          fields: const {'description': 'Nội dung', 'validFrom': 'Bắt đầu', 'validTo': 'Kết thúc'},
        ),
        if (editable) TextButton(onPressed: () => edit(offer), child: const Text('Sửa')),
        if (editable && !ended && offer['status'] == 'DRAFT')
          TextButton(
            onPressed: () => cubit.transitionOffer(id, 'activate'),
            child: const Text('Kích hoạt'),
          ),
        if (state.writable && offer['status'] == 'ACTIVE' && ended)
          TextButton(
            onPressed: () => cubit.transitionOffer(id, 'expire'),
            child: const Text('Xác nhận hết hạn'),
          ),
        if (state.writable && offer['status'] != 'ARCHIVED')
          TextButton(
            onPressed: () async {
              if (await showConfirmSheet(
                context,
                title: 'Ngừng ưu đãi?',
                message: textOf(offer, 'title'),
                confirmLabel: 'Ngừng ưu đãi',
              )) {
                await cubit.transitionOffer(id, 'deactivate');
              }
            },
            child: const Text('Ngừng ưu đãi'),
          ),
      ],
    );
  }
}
