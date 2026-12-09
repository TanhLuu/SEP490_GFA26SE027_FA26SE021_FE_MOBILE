import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_information_sheet.dart';
import 'assistant_chat_scaffold.dart';

class AssistantChatView extends StatefulWidget {
  const AssistantChatView({super.key, required this.associationName});
  final String associationName;
  @override
  State<AssistantChatView> createState() => _ChatState();
}

class _ChatState extends State<AssistantChatView> with WidgetsBindingObserver {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final focus = FocusNode();
  int _resetCount = 0, _submissions = 0;
  bool _showLatest = false, _forceReveal = false;
  bool get _nearBottom => !scroll.hasClients || scroll.position.extentAfter <= AppSpacing.s12;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller.addListener(_inputChanged);
    scroll.addListener(_onScroll);
  }

  void _inputChanged() {
    if (mounted) setState(() {});
  }

  void _onScroll() {
    final show = !_nearBottom;
    if (mounted && show != _showLatest) {
      setState(() {
        _showLatest = show;
      });
    }
  }

  void _revealLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    _forceReveal = true;
    context.read<AssistantBloc>().add(AssistantSendRequested(controller.text));
  }

  void _retry() {
    _forceReveal = true;
    context.read<AssistantBloc>().add(const AssistantRetryRequested());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final bloc = context.read<AssistantBloc>();
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      bloc.add(const AssistantBackgrounded());
    }
    if (state == AppLifecycleState.resumed) bloc.add(AssistantResumed());
  }

  void _information() {
    focus.unfocus();
    final bloc = context.read<AssistantBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: AssistantInformationSheet(associationName: widget.associationName),
      ),
    );
  }

  void _changed(AssistantState state) {
    final reveal = _forceReveal || _nearBottom;
    _forceReveal = false;
    if (state.resetCount != _resetCount) {
      controller.clear();
      _resetCount = state.resetCount;
    }
    if (state.submissions != _submissions) {
      _submissions = state.submissions;
      if (controller.text.trim() == state.lastSubmittedText) controller.clear();
    }
    if (reveal) _revealLatest();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.removeListener(_inputChanged);
    scroll.removeListener(_onScroll);
    controller.dispose();
    scroll.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AssistantBloc, AssistantState>(
    listenWhen: (old, next) =>
        old.messages != next.messages ||
        old.completed != next.completed ||
        old.submissions != next.submissions ||
        old.resetCount != next.resetCount ||
        old.phase != next.phase,
    listener: (_, state) => _changed(state),
    builder: (context, state) => AssistantChatScaffold(
      state: state,
      controller: controller,
      focus: focus,
      scroll: scroll,
      showLatest: _showLatest,
      onSend: _send,
      onRetry: _retry,
      onLatest: _revealLatest,
      onInformation: _information,
      onPick: (question) {
        controller
          ..text = question
          ..selection = TextSelection.collapsed(offset: question.length);
        focus.requestFocus();
      },
    ),
  );
}
