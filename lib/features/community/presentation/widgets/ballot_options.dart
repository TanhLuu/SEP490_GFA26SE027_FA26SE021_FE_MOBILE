import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/app_ui.dart';

import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

class CommunityBallotContent extends StatelessWidget {
  const CommunityBallotContent({
    super.key,
    required this.open,
    required this.cubit,
    required this.ballot,
    required this.state,
  });

  final bool open;
  final BallotCubit cubit;
  final VotingParticipation ballot;

  final BallotState state;

  @override
  Widget build(BuildContext context) {
    final open = this.open;
    final cubit = this.cubit;
    final ballot = this.ballot;
    final state = this.state;
    return RadioGroup<String>(
      groupValue: state.selectedOptionId,
      onChanged: (value) => value == null || !open ? null : cubit.choose(value),
      child: Column(
        children: [
          for (final option in ballot.options)
            ChoiceFrame(
              selected: state.selectedOptionId == option.votingOptionId,
              child: RadioListTile<String>(
                value: option.votingOptionId,
                controlAffinity: ListTileControlAffinity.trailing,
                minTileHeight: 60,
                title: Text(
                  option.optionText,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 17,
                    fontWeight: state.selectedOptionId == option.votingOptionId
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
                enabled: open && !state.casting,
              ),
            ),
        ],
      ),
    );
  }
}
