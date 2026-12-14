import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/app_ui.dart';

import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

class BallotOptions extends StatelessWidget {
  const BallotOptions({
    super.key,
    required this.open,
    required this.bloc,
    required this.ballot,
    required this.state,
  });

  final bool open;
  final BallotBloc bloc;
  final VotingParticipation ballot;
  final BallotState state;

  @override
  Widget build(BuildContext context) {
    final selected = open || state.votedNow ? state.selectedOptionId : null;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (value) => value == null || !open ? null : bloc.add(BallotChooseRequested(value)),
      child: Column(
        children: [
          for (final option in ballot.options)
            ChoiceFrame(
              selected: selected == option.votingOptionId,
              child: RadioListTile<String>(
                value: option.votingOptionId,
                controlAffinity: ListTileControlAffinity.trailing,
                minTileHeight: 60,
                title: Text(
                  option.optionText,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 17,
                    fontWeight: selected == option.votingOptionId
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
                enabled: open && !state.casting && !state.loading,
              ),
            ),
        ],
      ),
    );
  }
}
