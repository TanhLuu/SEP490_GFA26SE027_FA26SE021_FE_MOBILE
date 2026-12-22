import '../../domain/verification_case_view.dart';

import '../../domain/company_record.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/network/json_readers.dart';

import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_form.dart';

import '../bloc/company_bloc.dart';
import '../bloc/verification_bloc.dart';
import '../company_fields.dart';
import '../pages/verification_page_helpers.dart';
import 'company_documents_section.dart';
import 'verification_case_card.dart';
import 'verification_records.dart';

class VerificationView extends StatelessWidget {
  const VerificationView({super.key});

  Future<void> _request(
    BuildContext context,
    CompanyRecord company, {
    VerificationCaseView? editing,
  }) async {
    final bloc = context.read<VerificationBloc>();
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
      await bloc.ask(VerificationCreateChangeRequestRequested(payload));
    } else {
      await bloc.ask(VerificationUpdateChangeRequestRequested(editing, payload));
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = context.select<CompanyBloc, CompanyRecord>(
      (bloc) => bloc.state.profile?.company ?? const CompanyRecord(),
    );
    return BlocConsumer<VerificationBloc, VerificationState>(
      listenWhen: (previous, next) => next.failure != null && previous.failure != next.failure,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(verificationFailure(state.failure!)))),
      builder: (context, state) {
        final bloc = context.read<VerificationBloc>();
        final active = company.status == 'ACTIVE';
        return Scaffold(
          appBar: dLargeTitleBar(
            'Xác minh & thay đổi thông tin',
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: state.busy ? null : () => bloc.add(VerificationLoadRequested()),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _VerificationBody(
            bloc: bloc,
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

class _VerificationBody extends StatelessWidget {
  const _VerificationBody({
    required this.bloc,
    required this.active,
    required this.company,
    required this.state,
    required this.request,
  });

  final VerificationBloc bloc;
  final bool active;
  final CompanyRecord company;
  final VerificationState state;
  final Future<void> Function(BuildContext, CompanyRecord, {VerificationCaseView? editing}) request;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => bloc.ask(VerificationLoadRequested()),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          _VerifiedInfoCard(
            enabled: state.writable && !state.hasOpenChangeRequest && active,
            suspended: company.hasValues && !active,
            onRequest: () => request(context, company),
          ),
          for (final view in state.open)
            VerificationCaseCard(
              key: ValueKey(view.record.caseId),
              view: view,
              company: company,
              onEdit: () => request(context, company, editing: view),
            ),
          const CompanyDocumentsSection(),
          const DHeading('Lịch sử', top: 20),
          VerificationRecords(closed: state.closed, changes: state.changes),
        ],
      ),
    );
  }
}

/// What is verified and how to change it, in one compact block.
class _VerifiedInfoCard extends StatelessWidget {
  const _VerifiedInfoCard({
    required this.enabled,
    required this.suspended,
    required this.onRequest,
  });
  final bool enabled;
  final bool suspended;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) => DQuietBox(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Thông tin đã xác minh', style: AppTypography.bodySemiBold),
                    const SizedBox(height: 2),
                    Text(
                      suspended
                          ? 'Doanh nghiệp đang bị đình chỉ nên chưa thể gửi yêu cầu thay đổi.'
                          : 'Tên, mã số thuế, liên hệ và ngày thành lập chỉ đổi sau khi nền tảng duyệt.',
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: enabled ? onRequest : null,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Yêu cầu thay đổi thông tin'),
            ),
          ),
        ],
      ),
    ),
  );
}
