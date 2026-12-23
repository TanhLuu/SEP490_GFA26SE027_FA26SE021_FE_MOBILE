import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../bloc/support_detail_bloc.dart';
import 'support_message_entry.dart';
import 'support_request_summary.dart';

/// Keep off-screen attachments unmounted until their message reaches the viewport.
class SupportThread extends StatelessWidget {
  const SupportThread({super.key, required this.state, required this.requestId});
  final SupportDetailState state;
  final String requestId;

  @override
  Widget build(BuildContext context) => ListView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
    itemCount: state.request == null ? 1 : state.messages.length + 2,
    itemBuilder: (context, index) {
      if (index == 0) return _ThreadHeader(state: state);
      if (index <= state.messages.length) {
        return SupportMessageEntry(message: state.messages[index - 1], requestId: requestId);
      }
      return _ThreadFooter(state: state);
    },
  );
}

class _ThreadHeader extends StatelessWidget {
  const _ThreadHeader({required this.state});
  final SupportDetailState state;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SupportDetailBloc>();
    final request = state.request;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.busy || state.loading || (request == null && state.error == null))
          const LinearProgressIndicator(),
        if (state.error != null && !state.canReply) ...[
          InlineAlert(tone: AlertTone.danger, message: state.error!),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: state.busy || state.loading
                  ? null
                  : () => bloc.add(SupportDetailLoadRequested()),
              child: const Text('Thử lại'),
            ),
          ),
        ],
        if (request != null) ...[
          SupportRequestSummary(request: request),
          const DHeading('Trao đổi'),
          if (state.page * 20 < state.total)
            Center(
              child: TextButton(
                onPressed: state.loading || state.busy
                    ? null
                    : () => bloc.add(SupportDetailLoadRequested(page: state.page + 1)),
                child: const Text('Xem trao đổi cũ hơn'),
              ),
            ),
        ],
      ],
    );
  }
}

class _ThreadFooter extends StatelessWidget {
  const _ThreadFooter({required this.state});
  final SupportDetailState state;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SupportDetailBloc>();
    return Column(
      children: [
        if (state.page > 1)
          Center(
            child: TextButton(
              onPressed: state.loading || state.busy
                  ? null
                  : () => bloc.add(SupportDetailLoadRequested(page: state.page - 1)),
              child: const Text('Xem trao đổi mới hơn'),
            ),
          ),
        if (state.request?.open == true && !state.myTurn)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Đang chờ bên hỗ trợ phản hồi. Bạn có thể trả lời sau khi họ phản hồi.',
              textAlign: TextAlign.center,
              style: AppTypography.caption,
            ),
          ),
      ],
    );
  }
}
