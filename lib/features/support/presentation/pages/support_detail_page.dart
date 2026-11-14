import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/support_repository.dart';
import '../bloc/support_detail_bloc.dart';
import '../widgets/support_composer.dart';
import '../widgets/support_message_entry.dart';
import '../widgets/support_request_summary.dart';
import '../widgets/support_view_helpers.dart';

class SupportDetailPage extends StatelessWidget {
  const SupportDetailPage({super.key, required this.requestId});
  final String requestId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SupportDetailBloc(
      context.read<SupportRepository>(),
      supportOwnerCompany(context),
      requestId,
    )..add(SupportDetailLoadRequested()),
    child: _SupportDetailView(requestId: requestId),
  );
}

class _SupportDetailView extends StatefulWidget {
  const _SupportDetailView({required this.requestId});
  final String requestId;
  @override
  State<_SupportDetailView> createState() => _SupportDetailViewState();
}

class _SupportDetailViewState extends State<_SupportDetailView> {
  final _body = TextEditingController();
  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SupportDetailBloc, SupportDetailState>(
    listenWhen: (previous, current) => previous.sentCount != current.sentCount,
    listener: (_, _) => _body.clear(),
    builder: (context, state) {
      final bloc = context.read<SupportDetailBloc>();
      final request = state.request;
      final composing = state.canReply;
      return Scaffold(
        appBar: AppBar(),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => bloc.ask(SupportDetailLoadRequested()),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (state.busy || state.loading) const LinearProgressIndicator(),
                    if (state.error != null && !composing)
                      InlineAlert(tone: AlertTone.danger, message: state.error!),
                    if (request == null && state.error == null) const LinearProgressIndicator(),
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
                      for (final message in state.messages)
                        SupportMessageEntry(message: message, requestId: widget.requestId),
                      if (state.page > 1)
                        Center(
                          child: TextButton(
                            onPressed: state.loading || state.busy
                                ? null
                                : () => bloc.add(SupportDetailLoadRequested(page: state.page - 1)),
                            child: const Text('Xem trao đổi mới hơn'),
                          ),
                        ),
                      if (request.open && !state.myTurn)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'Đang chờ bên hỗ trợ phản hồi. Bạn có thể trả lời sau khi họ phản hồi.',
                            textAlign: TextAlign.center,
                            style: AppTypography.caption,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (composing) SupportComposer(body: _body),
          ],
        ),
      );
    },
  );
}
