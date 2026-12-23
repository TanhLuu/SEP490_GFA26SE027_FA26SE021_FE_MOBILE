import '../../domain/verification_case_view.dart';

import '../../domain/company_record.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';

import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';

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
    await showRecordForm(
      context,
      title: editing == null ? 'Yêu cầu thay đổi thông tin' : 'Sửa yêu cầu thay đổi',
      fields: changeRequestFields,
      initial: initial,
      note:
          'Chỉ sửa những thông tin cần thay đổi. Thông tin hiện tại được giữ nguyên cho đến khi quản trị nền tảng duyệt.',
      onSubmit: (values) => _send(bloc, current, values, editing?.record.caseId),
    );
  }

  /// Null when the request was saved, otherwise what to tell the user; the form stays open then.
  Future<String?> _send(
    VerificationBloc bloc,
    Map<String, String> current,
    Json values,
    String? caseId,
  ) async {
    final changed = <String, Object?>{
      for (final key in verifiedFieldLabels.keys)
        if (textOf(values, key).trim() != (current[key] ?? '').trim())
          key: textOf(values, key).trim(),
    };
    if (changed.isEmpty) return 'Chưa có thông tin nào khác với hiện tại.';
    // The last answer was an error, perhaps after the request had been saved: look before sending again.
    if (bloc.state.failure != null) await bloc.ask(VerificationLoadRequested());
    final payload = {'reason': textOf(values, 'reason').trim(), ...changed};
    final bool saved;
    if (caseId == null) {
      if (bloc.state.hasOpenChangeRequest) {
        return 'Đã có một yêu cầu thay đổi đang mở. Đóng biểu mẫu này để xem yêu cầu đó.';
      }
      saved = await bloc.ask(VerificationCreateChangeRequestRequested(payload));
    } else {
      final fresh = bloc.state.open.where((view) => view.record.caseId == caseId).firstOrNull;
      if (fresh == null) return 'Yêu cầu này đã đóng. Đóng biểu mẫu để xem trạng thái mới nhất.';
      saved = await bloc.ask(VerificationUpdateChangeRequestRequested(fresh, payload));
    }
    if (saved) return null;
    final failure = bloc.state.failure;
    return failure == null ? 'Chưa gửi được. Vui lòng thử lại.' : verificationFailure(failure);
  }

  static Future<void> _reload(BuildContext context) => Future.wait([
    context.read<CompanyBloc>().ask(CompanyLoadRequested()),
    context.read<VerificationBloc>().ask(VerificationLoadRequested()),
  ]);

  @override
  Widget build(BuildContext context) {
    final company = context.select<CompanyBloc, CompanyRecord>(
      (bloc) => bloc.state.profile?.company ?? const CompanyRecord(),
    );
    final companyFailure = context.select<CompanyBloc, AppFailure?>(
      (bloc) => bloc.state.profile == null ? bloc.state.failure : null,
    );
    return BlocConsumer<VerificationBloc, VerificationState>(
      // A failed first load is shown on the page, and the open form shows its own errors.
      listenWhen: (previous, next) =>
          next.loaded &&
          next.failure != null &&
          previous.failure != next.failure &&
          ModalRoute.of(context)?.isCurrent != false,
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
                onPressed: state.busy ? null : () => _reload(context),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _VerificationBody(
            bloc: bloc,
            active: active,
            company: company,
            state: state,
            failure: state.loaded ? companyFailure : state.failure ?? companyFailure,
            request: _request,
            reload: () => _reload(context),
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
    required this.failure,
    required this.request,
    required this.reload,
  });

  final VerificationBloc bloc;
  final bool active;
  final CompanyRecord company;
  final VerificationState state;

  /// What kept the page from being read at all.
  final AppFailure? failure;
  final Future<void> Function() reload;
  final Future<void> Function(BuildContext, CompanyRecord, {VerificationCaseView? editing}) request;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          if (failure != null) RecordError(failure: failure!, reload: reload),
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
          if (state.loaded) ...[
            const CompanyDocumentsSection(),
            const DHeading('Lịch sử', top: 20),
            VerificationRecords(closed: state.closed, changes: state.changes),
          ],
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
