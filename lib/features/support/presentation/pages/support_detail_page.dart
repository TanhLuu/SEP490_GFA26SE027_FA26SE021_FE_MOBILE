import '../../../../core/widgets/d_list.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/unsaved_changes.dart';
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
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // The answer appears while the page is open, without pulling down.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final bloc = context.read<SupportDetailBloc>();
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (bloc.state.request?.open == true &&
          ModalRoute.of(context)?.isCurrent != false &&
          (lifecycle == null || lifecycle == AppLifecycleState.resumed)) {
        bloc.add(SupportDetailLoadRequested(quiet: true));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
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
      return ListenableBuilder(
        listenable: _body,
        builder: (context, page) => UnsavedChanges(
          dirty:
              composing && !state.busy && (_body.text.trim().isNotEmpty || state.images.isNotEmpty),
          child: page!,
        ),
        child: Scaffold(
          appBar: dLargeTitleBar('Yêu cầu hỗ trợ'),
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
        ),
      );
    },
  );
}
