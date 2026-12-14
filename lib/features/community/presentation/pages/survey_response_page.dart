import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/community_repository.dart';

import '../bloc/community_blocs.dart';

import '../widgets/community_widgets.dart';

import '../widgets/community_survey_form.dart';

class SurveyResponsePage extends StatelessWidget {
  const SurveyResponsePage({super.key, required this.surveyId, this.tenantId});
  final String surveyId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Khảo sát',
    tenantId: tenantId,
    child: (context, association) => BlocProvider(
      key: ValueKey(surveyId),
      create: (_) =>
          SurveyFormBloc(context.read<CommunityRepository>(), association.tenantId, surveyId)
            ..add(const SurveyFormLoadRequested()),
      child: const CommunitySurveyForm(),
    ),
  );
}
