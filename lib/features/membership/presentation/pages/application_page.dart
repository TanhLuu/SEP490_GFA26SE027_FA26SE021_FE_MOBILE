import '../../../company/domain/company_document.dart';
import 'package:bizconnect_mobile/features/support/support_api.dart';
import 'package:file_picker/file_picker.dart';
import '../workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_format.dart' show displayDay, displayValue;
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_widgets.dart';
import '../../domain/membership_repository.dart';
import '../bloc/membership_blocs.dart';
import '../widgets/open_member_detail.dart';
import 'membership_page.dart';

class ApplicationPage extends StatelessWidget {
  const ApplicationPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ApplicationBloc(context.read<MembershipRepository>(), ownerCompanyId(context), id)
          ..add(const ApplicationLoadRequested()),
    child: const _ApplicationView(),
  );
}

class _ApplicationView extends StatelessWidget {
  const _ApplicationView();
  @override
  Widget build(BuildContext context) => BlocBuilder<ApplicationBloc, ApplicationState>(
    builder: (context, state) {
      final bloc = context.read<ApplicationBloc>();
      return Scaffold(
        appBar: dLargeTitleBar(
          'Yêu cầu gia nhập',
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : () => bloc.add(const ApplicationLoadRequested()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: () => bloc.add(const ApplicationLoadRequested()),
                message: workflowFailure(state.failure!),
              ),
            if (state.view != null) ...[
              DDetailHeader(
                eyebrow: 'Yêu cầu gia nhập',
                title: state.application.tenantName.isEmpty
                    ? 'Hiệp hội'
                    : state.application.tenantName,
                status:
                    membershipApplicationStatuses[state.application.status] ??
                    statusLabel(state.application.status),
                statusColor: dStatusColor(state.application.status),
                detail: (state.application.submittedAt ?? '').isEmpty
                    ? null
                    : 'gửi ${displayValue((state.application.submittedAt ?? ''))}',
              ),
              if (state.application.status == 'SUBMITTED' &&
                  (state.application.expiresAt ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s2),
                  child: InlineAlert(
                    message:
                        'Hiệp hội xét duyệt trước hết ngày ${displayDay(state.application.expiresAt!)}. '
                        'Quá hạn mà chưa được xét, yêu cầu sẽ hết hạn và bạn có thể gửi yêu cầu mới.',
                  ),
                ),
              const SizedBox(height: 8),
              RecordCard(
                title: 'Thông tin yêu cầu',
                children: [
                  RecordFacts(
                    row: state.application.displayValues(),
                    fields: {
                      'tenantName': 'Hiệp hội',
                      'decisionReason': 'Ghi chú / lý do từ chối',
                      'submittedAt': 'Ngày gửi',
                      'expiresAt': 'Hạn xét duyệt',
                      'reviewedAt':
                          const {
                            'WITHDRAWN': 'Ngày rút',
                            'REJECTED': 'Ngày từ chối',
                            'EXPIRED': 'Ngày hết hạn',
                          }[state.application.status] ??
                          'Ngày duyệt',
                    },
                  ),
                  if (state.application.status == 'APPROVED') ...[
                    const Text(
                      'Hiệp hội đã chấp nhận gia nhập. Chọn gói và thanh toán để bắt đầu, hoặc xem gói đang dùng.',
                    ),
                    FilledButton(
                      onPressed: () => openMembershipOf(context, state.application.tenantId),
                      child: const Text('Mở gói hội viên'),
                    ),
                  ],
                ],
              ),
              _ApplicationCompanyRecord(state: state),
              if (state.canWithdraw) ...[
                const SizedBox(height: AppSpacing.s2),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.dangerAction),
                  onPressed: () => _withdraw(context, bloc),
                  child: const Text('Rút yêu cầu'),
                ),
              ],
              if (state.application.status == 'EXPIRED')
                const Text(
                  'Hiệp hội chưa xét duyệt trong 30 ngày nên yêu cầu đã hết hạn. Bạn có thể gửi yêu cầu mới.',
                ),
              if (state.application.status == 'WITHDRAWN')
                const Text(
                  'Bạn đã rút yêu cầu này. Có thể gửi yêu cầu mới tới hiệp hội bất cứ lúc nào.',
                ),
              const SizedBox(height: AppSpacing.s4),
              ReportSupportProblem(tenantId: state.application.tenantId),
            ],
          ],
        ),
      );
    },
  );
}

/// Confirms before taking the request back; the association no longer sees it to review.
Future<void> _withdraw(BuildContext context, ApplicationBloc bloc) async {
  if (!await showConfirmSheet(
    context,
    title: 'Rút yêu cầu gia nhập?',
    message:
        'Hiệp hội sẽ không xét duyệt yêu cầu này nữa. Muốn tham gia, bạn có thể gửi yêu cầu mới.',
    confirmLabel: 'Rút yêu cầu',
  )) {
    return;
  }
  bloc.add(const ApplicationWithdrawRequested());
}

class _ApplicationCompanyRecord extends StatelessWidget {
  const _ApplicationCompanyRecord({required this.state});

  final ApplicationState state;

  @override
  Widget build(BuildContext context) {
    return RecordCard(
      title: 'Hồ sơ doanh nghiệp',
      children: [
        if (state.view!.approvedRegistrationStatus == 'APPROVED')
          const Text(
            'Hiệp hội sử dụng hồ sơ này để quyết định gia nhập. Không cần nộp lại tài liệu.',
          )
        else
          const Text('Hồ sơ doanh nghiệp chưa được BizConnect duyệt.'),
        for (final document in state.view!.documents)
          DListRow(
            leading: Icon(Icons.description_outlined, color: AppColors.textSecondary),
            title: document.documentTypeName.isEmpty
                ? 'Giấy tờ doanh nghiệp'
                : document.documentTypeName,
            subtitle: document.fileName,
            last: true,
            trailing: IconButton(
              tooltip: 'Tải ${document.fileName}',
              onPressed: state.busy ? null : () => _download(context, document),
              icon: Icon(Icons.download_rounded, color: AppColors.link),
            ),
          ),
      ],
    );
  }
}

Future<void> _download(BuildContext context, CompanyDocument document) async {
  final bloc = context.read<ApplicationBloc>();
  try {
    final bytes = await bloc.ask(ApplicationDownloadDocumentRequested(document.documentId));
    await FilePicker.saveFile(
      fileName: document.fileName.split(RegExp(r'[/\\]')).last,
      bytes: bytes,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tải được tài liệu. Kiểm tra quyền truy cập hoặc thử lại.'),
        ),
      );
    }
  }
}
