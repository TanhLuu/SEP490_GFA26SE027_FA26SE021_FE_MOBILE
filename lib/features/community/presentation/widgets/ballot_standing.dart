import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/ballot_bloc.dart';
import 'failure_notice.dart';

class BallotStanding extends StatelessWidget {
  const BallotStanding({super.key, required this.ballot, required this.phase, required this.state});

  final VotingParticipation ballot;
  final VotingPhase phase;
  final BallotState state;

  String? get _resultMessage => switch (phase) {
    VotingPhase.open => 'Phiên biểu quyết đang diễn ra.',
    VotingPhase.scheduled => 'Phiên biểu quyết chưa mở.',
    VotingPhase.unavailable => 'Phiên biểu quyết chưa khả dụng.',
    VotingPhase.cancelled => null,
    VotingPhase.ended
        when state.loading ||
            state.casting ||
            state.results != null ||
            state.failure != null ||
            state.refreshFailure != null =>
      null,
    VotingPhase.ended when ballot.resultVisibility == 'INTERNAL_ONLY' =>
      'Kết quả chỉ dành cho ban quản trị hiệp hội.',
    VotingPhase.ended when ballot.status == 'OPEN' =>
      'Hệ thống đang cập nhật phiên. Kéo xuống để kiểm tra kết quả.',
    VotingPhase.ended
        when ballot.resultVisibility == 'PUBLISHED_AFTER_CLOSE' && ballot.publishedAt == null =>
      'Hiệp hội chưa công bố kết quả.',
    VotingPhase.ended => 'Hiện chưa có kết quả để hiển thị.',
  };

  @override
  Widget build(BuildContext context) {
    if (phase == VotingPhase.cancelled) {
      return InlineAlert(
        tone: AlertTone.danger,
        title: 'Phiên biểu quyết đã bị hủy',
        message: ballot.cancellationReason == null
            ? 'Hiệp hội sẽ không công bố kết quả.'
            : 'Lý do: ${ballot.cancellationReason}',
      );
    }
    final failure = state.needsVoteCheck ? state.failure : state.refreshFailure ?? state.failure;
    final message = _resultMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phase == VotingPhase.ended)
          InlineAlert(
            title: 'Phiên biểu quyết đã đóng',
            message: [
              if (ballot.closeReason != null) 'Lý do đóng sớm: ${ballot.closeReason}',
              if (state.casting || state.loading && !ballot.hasVoted)
                'Đang xác nhận trạng thái phiếu.'
              else if (!ballot.hasVoted && !state.needsVoteCheck && state.refreshFailure == null)
                'Bạn chưa bỏ phiếu trong phiên này.',
              'Hệ thống không còn nhận phiếu.',
            ].join('\n'),
          ),
        if (ballot.hasVoted)
          const InlineAlert(
            tone: AlertTone.success,
            title: 'Doanh nghiệp đã bỏ phiếu',
            message:
                'Mỗi doanh nghiệp chỉ bỏ một phiếu kín. Hệ thống không lưu liên kết giữa doanh nghiệp và phương án đã chọn.',
          ),
        if (failure != null && !state.loading)
          FailureNotice(
            failure: failure,
            message: state.needsVoteCheck
                ? 'Chưa thể xác nhận phiếu của bạn. Bấm “Thử lại” để kiểm tra trạng thái phiếu.'
                : state.refreshFailure != null
                ? 'Chưa cập nhật được phiên biểu quyết. Vui lòng thử lại.'
                : phase == VotingPhase.ended && ballot.canRequestResults
                ? 'Chưa tải được kết quả biểu quyết. Vui lòng thử lại.'
                : communityMessage(failure, votingCopy),
            onRetry:
                phase == VotingPhase.ended || state.needsVoteCheck || state.refreshFailure != null
                ? () => context.read<BallotBloc>().add(const BallotLoadRequested())
                : null,
          ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Text(message, style: AppTypography.bodyMedium),
          ),
      ],
    );
  }
}
