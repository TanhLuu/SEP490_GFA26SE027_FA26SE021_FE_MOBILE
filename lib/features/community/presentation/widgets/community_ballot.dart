import '../../../../core/widgets/d_list.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';
import 'ballot_options.dart';
import 'ballot_standing.dart';
import 'community_ballot_panel.dart';
import 'community_results.dart';
import 'community_widgets.dart';

class CommunityBallot extends StatefulWidget {
  const CommunityBallot({super.key, required this.associationName, this.clock});

  /// A notification can open a vote of another association than the chosen one, so the bar names it.
  final String associationName;
  final DateTime Function()? clock;

  @override
  State<CommunityBallot> createState() => _CommunityBallotState();
}

class _CommunityBallotState extends State<CommunityBallot> with WidgetsBindingObserver {
  Timer? _boundary;
  DateTime? _deadline;
  bool _visible = true;
  bool _paused = false;
  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _schedule(context.read<BallotBloc>().state);
  }

  void _schedule(BallotState state) {
    _boundary?.cancel();
    final ballot = state.ballot;
    if (ballot == null || ballot.status != 'OPEN') {
      _deadline = null;
      return;
    }
    final now = _now;
    if (now.isBefore(ballot.closesAt)) _deadline = ballot.closesAt;
    if (!_visible || _paused) return;
    if (!now.isBefore(ballot.closesAt)) {
      if (_deadline == ballot.closesAt && !state.casting) {
        _deadline = null;
        if (!state.loading) context.read<BallotBloc>().add(BallotRefreshRequested());
      }
      return;
    }
    final next = now.isBefore(ballot.opensAt) ? ballot.opensAt : ballot.closesAt;
    _boundary = Timer(next.difference(now), _refreshTime);
  }

  void _refreshTime() {
    _schedule(context.read<BallotBloc>().state);
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    if (_paused) {
      _boundary?.cancel();
    } else {
      _refreshTime();
    }
  }

  @override
  void dispose() {
    _boundary?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _confirm(BuildContext context, BallotState state) async {
    final option = state.ballot!.options.firstWhere(
      (o) => o.votingOptionId == state.selectedOptionId,
    );
    final confirmed = await showConfirmSheet(
      context,
      title: 'Xác nhận bỏ phiếu',
      message: 'Bạn chọn: ${option.optionText}. Sau khi bỏ phiếu không thể thay đổi.',
      confirmLabel: 'Bỏ phiếu',
    );
    if (confirmed && context.mounted) await context.read<BallotBloc>().ask(BallotCastRequested());
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<BallotBloc, BallotState>(
    listenWhen: (previous, next) =>
        previous.ballot != next.ballot ||
        previous.casting != next.casting ||
        previous.loading != next.loading,
    listener: (context, state) => _schedule(state),
    builder: (context, state) {
      final phase = state.ballot?.phaseAt(_now);
      final open = phase == VotingPhase.open && !state.ballot!.hasVoted && !state.needsVoteCheck;
      return Scaffold(
        appBar: dWidgetTitleBar(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Biểu quyết', maxLines: 1, style: AppTypography.bodySemiBold),
              Text(
                widget.associationName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
        bottomNavigationBar: open ? _BallotSubmitBar(state: state, confirm: _confirm) : null,
        body: RefreshIndicator(
          onRefresh: () => context.read<BallotBloc>().ask(BallotRefreshRequested()),
          child: _CommunityBallotList(state: state, phase: phase, open: open),
        ),
      );
    },
  );
}

class _CommunityBallotList extends StatelessWidget {
  const _CommunityBallotList({required this.state, required this.phase, required this.open});

  final VotingPhase? phase;
  final bool open;
  final BallotState state;

  @override
  Widget build(BuildContext context) {
    final ballot = state.ballot;
    final bloc = context.read<BallotBloc>();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (state.loading) const LinearProgressIndicator(),
        if (ballot == null && state.failure != null)
          FailureNotice(
            failure: state.failure!,
            message: communityMessage(state.failure!, votingCopy),
            onRetry: () => bloc.add(const BallotLoadRequested()),
          ),
        if (ballot != null) ...[
          Text(
            phase == VotingPhase.cancelled
                ? 'Biểu quyết'
                : 'Biểu quyết · ${votingClosingTime(ballot.closesAt, ballot.closedAt)}',
            style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: AppColors.success),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              ballot.title,
              style: AppTypography.brandTitle.copyWith(
                fontSize: 28,
                height: 34 / 28,
                letterSpacing: -.6,
              ),
            ),
          ),
          if (ballot.description?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              ballot.description!,
              style: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 6),
          Text('Mở từ ${when(ballot.opensAt)}', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s4),
          BallotStanding(ballot: ballot, phase: phase!, state: state),
          if (phase != VotingPhase.cancelled) ...[
            const SizedBox(height: AppSpacing.s2),
            BallotOptions(open: open, bloc: bloc, ballot: ballot, state: state),
            const SizedBox(height: AppSpacing.s3),
            CommunityBallotPanel(ballot: ballot),
            if (state.results != null) CommunityResults(results: state.results!),
          ],
        ],
      ],
    );
  }
}

class _BallotSubmitBar extends StatelessWidget {
  const _BallotSubmitBar({required this.state, required this.confirm});

  final BallotState state;
  final Future<void> Function(BuildContext, BallotState) confirm;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoadingButton(
              label: 'Gửi phiếu',
              loading: state.casting,
              onPressed: state.loading || state.selectedOptionId == null
                  ? null
                  : () => confirm(context, state),
            ),
            const SizedBox(height: 8),
            Text(
              'Mỗi doanh nghiệp một phiếu kín.',
              textAlign: TextAlign.center,
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}
