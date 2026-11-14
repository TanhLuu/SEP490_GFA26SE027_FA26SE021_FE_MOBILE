import '../../domain/verification_case_view.dart';

import '../../domain/company_record.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/network/json_readers.dart';

import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';

import '../bloc/company_cubit.dart';
import '../bloc/verification_cubit.dart';
import '../company_fields.dart';
import '../pages/verification_page_helpers.dart';
import 'verification_case_card.dart';

class VerificationView extends StatelessWidget {
  const VerificationView({super.key});

  Future<void> _request(
    BuildContext context,
    CompanyRecord company, {
    VerificationCaseView? editing,
  }) async {
    final cubit = context.read<VerificationCubit>();
    final current = {for (final key in verifiedFieldLabels.keys) key: company.text(key)};
    final initial = editing == null
        ? current
        : {
            for (final key in verifiedFieldLabels.keys)
              key: editing.record.proposal(verificationProposalKeys[key]!).isEmpty
                  ? current[key]
                  : editing.record.proposal(verificationProposalKeys[key]!),
            'reason': editing.record.reason,
          };
    final values = await showRecordForm(
      context,
      title: editing == null ? 'Yêu cầu thay đổi thông tin' : 'Sửa yêu cầu thay đổi',
      fields: changeRequestFields,
      initial: initial,
      note:
          'Chỉ sửa những thông tin cần thay đổi. Thông tin hiện tại được giữ nguyên cho đến khi quản trị nền tảng duyệt.',
    );
    if (values == null || !context.mounted) return;
    final changed = <String, Object?>{
      for (final key in verifiedFieldLabels.keys)
        if (textOf(values, key).trim() != (current[key] ?? '').trim())
          key: textOf(values, key).trim(),
    };
    if (changed.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chưa có thông tin nào khác với hiện tại.')));
      return;
    }
    final payload = {'reason': textOf(values, 'reason').trim(), ...changed};
    if (editing == null) {
      await cubit.createChangeRequest(payload);
    } else {
      await cubit.updateChangeRequest(editing, payload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = context.select<CompanyCubit, CompanyRecord>(
      (cubit) => cubit.state.profile?.company ?? const CompanyRecord(),
    );
    return BlocConsumer<VerificationCubit, VerificationState>(
      listenWhen: (previous, next) => next.failure != null && previous.failure != next.failure,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(verificationFailure(state.failure!)))),
      builder: (context, state) {
        final cubit = context.read<VerificationCubit>();
        final active = company.status == 'ACTIVE';
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: state.busy ? null : cubit.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _VerificationViewContent(
            cubit: cubit,
            active: active,
            company: company,
            state: state,
            request: _request,
          ),
        );
      },
    );
  }
}

class _VerificationViewContent extends StatelessWidget {
  const _VerificationViewContent({
    required this.cubit,
    required this.active,
    required this.company,
    required this.state,
    required this.request,
  });

  final VerificationCubit cubit;
  final bool active;
  final CompanyRecord company;

  final VerificationState state;

  final Future<void> Function(BuildContext, CompanyRecord, {VerificationCaseView? editing}) request;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final cubit = this.cubit;
    final active = this.active;
    final company = this.company;
    final state = this.state;
    final request = this.request;
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const DLargeTitle('Xác minh & thay đổi thông tin'),
          if (state.loading || state.busy) const LinearProgressIndicator(),
          RecordCard(
            title: 'Thay đổi thông tin đã xác minh',
            children: [
              const Text(
                'Tên pháp lý, mã số thuế, tên hiển thị, thông tin liên hệ và ngày thành lập chỉ thay đổi sau khi quản trị nền tảng duyệt.',
              ),
              const SizedBox(height: AppSpacing.s3),
              FilledButton(
                onPressed: state.writable && !state.hasOpenChangeRequest && active
                    ? () => request(context, company)
                    : null,
                child: const Text('Yêu cầu thay đổi thông tin'),
              ),
              if (company.hasValues && !active)
                const Text('Doanh nghiệp đang bị đình chỉ nên chưa thể gửi yêu cầu thay đổi.'),
            ],
          ),
          for (final view in state.open)
            VerificationCaseCard(
              key: ValueKey(view.record.caseId),
              view: view,
              company: company,
              onEdit: () => request(context, company, editing: view),
            ),
          if (state.closed.isNotEmpty) ...[
            const DHeading('Hồ sơ đã đóng', top: 12),
            for (final (index, view) in state.closed.indexed)
              DListRow(
                title: verificationKindLabels[caseKind(view)] ?? '',
                lead: verificationStatusLabels[caseStatus(view)],
                leadColor: dStatusColor(caseStatus(view)),
                subtitle: [
                  verificationDate(view.record.updatedAt),
                  if (view.record.decisionReason.isNotEmpty) view.record.decisionReason,
                ].join(' · '),
                last: index == state.closed.length - 1,
              ),
          ],
          const DHeading('Lịch sử thay đổi hồ sơ', top: 12),
          if (state.changes.isEmpty)
            Text('Chưa có thay đổi nào được ghi nhận.', style: AppTypography.bodyMedium),
          for (final (index, change) in state.changes.indexed)
            DListRow(
              title: verificationHistoryLabels[change.field] ?? change.field,
              subtitle: verificationHistoryLine(change),
              last: index == state.changes.length - 1,
            ),
        ],
      ),
    );
  }
}
