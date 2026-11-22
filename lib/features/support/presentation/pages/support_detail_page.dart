import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/support_repository.dart';
import '../bloc/support_detail_bloc.dart';
import '../widgets/support_composer.dart';
import '../widgets/support_thread.dart';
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
      final composing = state.canReply;
      return Scaffold(
        appBar: AppBar(),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => bloc.ask(SupportDetailLoadRequested()),
                child: SupportThread(state: state, requestId: widget.requestId),
              ),
            ),
            if (composing) SupportComposer(body: _body),
          ],
        ),
      );
    },
  );
}
