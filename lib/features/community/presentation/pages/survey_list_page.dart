import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../community_routes.dart';
import '../widgets/community_widgets.dart';

import '../../../../app/router/business_shell.dart';

class SurveyListPage extends StatefulWidget {
  const SurveyListPage({super.key});
  @override
  State<SurveyListPage> createState() => _SurveyListPageState();
}

class _SurveyListPageState extends State<SurveyListPage> {
  String _view = 'pending';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Khảo sát',
    child: (context, association) => ParticipationPages<SurveySummary>(
      view: _view,
      fetch: (view, page) =>
          context.read<CommunityRepository>().surveys(association.tenantId, page, view: view),
      builder: (context, invalidate) => Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Khảo sát'))),
        body: PagedListView<SurveySummary>(
          copy: surveyCopy,
          forbiddenView: (failure) => EmptyNotice(
            title: 'Khảo sát chưa khả dụng',
            message: communityMessage(failure, surveyCopy),
          ),
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ParticipationViewFilter(
                label: 'Lọc khảo sát',
                value: _view,
                options: const {'pending': 'Cần trả lời', 'submitted': 'Đã trả lời'},
                onChanged: (value) => setState(() => _view = value),
              ),
            ],
          ),
          emptyTitle: _view == 'submitted'
              ? 'Chưa có khảo sát đã trả lời'
              : 'Không có khảo sát cần trả lời',
          emptyMessage: 'Khảo sát hiệp hội dành cho doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, survey) => Card(
            child: ListTile(
              title: Text(
                survey.title,
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${survey.status == 'CANCELLED' ? 'Đã hủy · ' : ''}${survey.alreadySubmitted ? 'Đã tham gia · ' : ''}${survey.anonymousResponse ? 'Ẩn danh · ' : ''}${survey.closesAt == null ? 'Không có hạn trả lời' : 'Hạn trả lời: ${when(survey.closesAt)}'}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(communitySurveyPath(survey.surveyId));
                if (context.mounted) invalidate();
              },
            ),
          ),
        ),
      ),
    ),
  );
}
