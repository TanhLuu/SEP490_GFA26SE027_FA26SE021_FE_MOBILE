import 'package:bizconnect_mobile/features/community/domain/voting_participation.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/community_messages.dart';

import '../bloc/community_cubits.dart';

import 'community_widgets.dart';

import 'community_back_to.dart';
import '../pages/community_pages_helpers.dart';
import 'community_ballot_content.dart';
import 'community_ballot_panel.dart';
import 'community_results.dart';

class CommunityBallot extends StatelessWidget {
  const CommunityBallot({super.key, required this.associationName});
  final String associationName;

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
    if (confirmed && context.mounted) await context.read<BallotCubit>().cast();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<BallotCubit, BallotState>(
    builder: (context, state) {
      final cubit = context.read<BallotCubit>();
      final ballot = state.ballot;
      final open = ballot != null && !ballot.hasVoted && ballot.acceptsVotesAt(DateTime.now());
      // Design D: the closing time over a large question, the choices as filled rows, the rules
      // in a quiet block and "Gửi phiếu" pinned at the bottom while the session takes votes.
      return Scaffold(
        // Design D: Back carries the association's short name.
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 4,
          title: CommunityBackTo(label: shortAssociationName(associationName)),
        ),
        bottomNavigationBar: open ? _CommunityBallotContent(state: state, confirm: _confirm) : null,
        body: _CommunityBallotList(ballot: ballot, cubit: cubit, open: open, state: state),
      );
    },
  );
}

class _CommunityBallotList extends StatelessWidget {
  const _CommunityBallotList({
    required this.ballot,
    required this.cubit,
    required this.open,
    required this.state,
  });

  final VotingParticipation? ballot;
  final BallotCubit cubit;
  final bool open;

  final BallotState state;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final ballot = this.ballot;
    final cubit = this.cubit;
    final open = this.open;
    final state = this.state;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (state.loading) const LinearProgressIndicator(),
        if (ballot == null && state.failure != null)
          FailureNotice(
            failure: state.failure!,
            message: communityMessage(state.failure!, votingCopy),
            onRetry: cubit.load,
          ),
        if (ballot != null) ...[
          Text(
            'Biểu quyết · đóng lúc ${when(ballot.closesAt)}',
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
          if (ballot.hasVoted)
            const InlineAlert(
              tone: AlertTone.success,
              message:
                  'Doanh nghiệp đã bỏ phiếu. Mỗi doanh nghiệp chỉ bỏ một phiếu kín: hệ thống không lưu liên kết giữa doanh nghiệp và phương án đã chọn.',
            ),
          if (state.failure != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s2),
              child: InlineAlert(
                tone: state.failure!.category == FailureCategory.conflict
                    ? AlertTone.info
                    : AlertTone.danger,
                message: communityMessage(state.failure!, votingCopy),
              ),
            ),
          if (!ballot.hasVoted && !open)
            const InlineAlert(message: 'Phiên không nhận phiếu vào thời điểm này.'),
          const SizedBox(height: AppSpacing.s2),
          CommunityBallotContent(open: open, cubit: cubit, ballot: ballot, state: state),
          const SizedBox(height: AppSpacing.s3),
          CommunityBallotPanel(ballot: ballot),
          if (state.results != null) CommunityResults(results: state.results!),
          if (state.resultsUnpublished)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.s4),
              child: Text('Kết quả chưa được hiệp hội công bố.'),
            ),
        ],
      ],
    );
  }
}

class _CommunityBallotContent extends StatelessWidget {
  const _CommunityBallotContent({required this.state, required this.confirm});

  final BallotState state;

  final Future<void> Function(BuildContext, BallotState) confirm;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final state = this.state;
    final confirm = this.confirm;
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
              onPressed: state.selectedOptionId == null ? null : () => confirm(context, state),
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
