import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/support_models.dart';
import '../bloc/support_list_bloc.dart';
import 'support_view_helpers.dart';

class SupportInbox extends StatelessWidget {
  const SupportInbox({
    super.key,
    required this.state,
    required this.companyAvailable,
    required this.onOpen,
  });
  final SupportListState state;
  final bool companyAvailable;
  final Future<void> Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SupportListBloc>();
    final items = state.items ?? const <SupportRequest>[];
    return RefreshIndicator(
      onRefresh: () async => Future.wait([
        bloc.ask(SupportListLoadRequested()),
        bloc.ask(SupportListLoadRecipientsRequested()),
      ]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (!companyAvailable)
            const InlineAlert(message: 'Quyền chủ doanh nghiệp chưa được xác nhận.'),
          Text(
            'Gửi yêu cầu tới BizConnect hoặc hiệp hội liên quan, kể cả khi doanh nghiệp đang bị đình chỉ.',
            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          if (state.recipientError != null) ...[
            InlineAlert(tone: AlertTone.warning, message: state.recipientError!),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => bloc.add(SupportListLoadRecipientsRequested()),
                child: const Text('Thử lại danh sách hiệp hội'),
              ),
            ),
          ],
          if (state.error != null) ...[
            InlineAlert(tone: AlertTone.danger, message: state.error!),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: state.loading ? null : () => bloc.add(SupportListLoadRequested()),
                child: const Text('Thử lại'),
              ),
            ),
          ],
          if (state.loading) const LinearProgressIndicator(),
          if (state.items != null && items.isEmpty) const _EmptySupportInbox(),
          for (final (index, item) in items.indexed)
            _SupportRequestTile(request: item, last: index == items.length - 1, onOpen: onOpen),
          if (state.total > 20) _SupportPagination(state: state),
        ],
      ),
    );
  }
}

class _EmptySupportInbox extends StatelessWidget {
  const _EmptySupportInbox();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Column(
      children: [
        Icon(Icons.support_agent_rounded, size: 40, color: AppColors.textPlaceholder),
        const SizedBox(height: 12),
        Text('Chưa có yêu cầu hỗ trợ nào.', style: AppTypography.bodyMedium),
      ],
    ),
  );
}

class _SupportRequestTile extends StatelessWidget {
  const _SupportRequestTile({required this.request, required this.last, required this.onOpen});
  final SupportRequest request;
  final bool last;
  final Future<void> Function(String) onOpen;
  @override
  Widget build(BuildContext context) => DListRow(
    title: request.subject,
    lead: request.statusLabel,
    leadColor: supportStatusColor(request.statusCode),
    subtitle: [
      'Gửi tới ${request.recipientLabel}',
      ?formatDateTime(DateTime.tryParse(request.createdAt)),
    ].join(' · '),
    last: last,
    onTap: () => onOpen(request.id),
  );
}

class _SupportPagination extends StatelessWidget {
  const _SupportPagination({required this.state});
  final SupportListState state;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      TextButton(
        onPressed: state.loading || state.page <= 1
            ? null
            : () => context.read<SupportListBloc>().add(
                SupportListLoadRequested(page: state.page - 1),
              ),
        child: const Text('Trang trước'),
      ),
      Text('${state.page} / ${(state.total / 20).ceil()}', style: AppTypography.caption),
      TextButton(
        onPressed: state.loading || state.page * 20 >= state.total
            ? null
            : () => context.read<SupportListBloc>().add(
                SupportListLoadRequested(page: state.page + 1),
              ),
        child: const Text('Trang sau'),
      ),
    ],
  );
}
