import '../../../../core/widgets/d_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/network/json_readers.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../networking_paths.dart';

import '../../../../app/router/business_shell.dart' show businessAppBar;
import '../widgets/activity_send_introduction.dart';
import 'activity_pages_helpers.dart';
import '../widgets/activity_introduction_tile.dart';

/// `Giới thiệu`: introductions received and sent between member businesses, and introducing two
/// businesses of the same association (as `/business/networking/introductions` on Web).
class IntroductionsPage extends StatefulWidget {
  const IntroductionsPage({super.key});

  @override
  State<IntroductionsPage> createState() => _IntroductionsPageState();
}

class _IntroductionsPageState extends State<IntroductionsPage> {
  String _status = '';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Giới thiệu',
    child: (context, association) {
      final repository = context.read<NetworkingRepository>();
      final companyId = ownCompanyId(context);
      return BlocProvider(
        key: ValueKey('${association.tenantId}|$_status'),
        create: (_) =>
            PagedCubit<Json>((page) => repository.introductions(companyId, page, status: _status))
              ..refresh(),
        child: Builder(
          builder: (context) => Scaffold(
            appBar: businessAppBar(
              context,
              AppBar(
                title: const Text('Giới thiệu'),
                actions: [
                  DHeaderPill(
                    label: 'Giới thiệu',
                    onTap: () async {
                      final sent = await showModalBottomSheet<bool>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        showDragHandle: true,
                        builder: (_) => RepositoryProvider.value(
                          value: repository,
                          child: ActivitySendIntroduction(
                            companyId: companyId,
                            tenantId: association.tenantId,
                          ),
                        ),
                      );
                      if (sent == true && context.mounted) {
                        await context.read<PagedCubit<Json>>().refresh();
                      }
                    },
                  ),
                ],
              ),
            ),
            body: PagedListView<Json>(
              copy: networkingCopy,
              describe: activityDescribe,
              emptyTitle: 'Chưa có lời giới thiệu nào',
              emptyMessage: 'Lời giới thiệu giữa các doanh nghiệp hội viên sẽ hiện ở đây.',
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Giới thiệu hai doanh nghiệp quen biết để họ kết nối, hoặc nhận lời giới thiệu '
                    'từ hội viên khác.',
                    style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ParticipationViewFilter(
                    label: 'Trạng thái',
                    value: _status,
                    options: {
                      '': 'Tất cả',
                      for (final key in const ['SENT', 'ACCEPTED', 'DECLINED', 'EXPIRED'])
                        key: activityIntroductionStatus[key]!.$1,
                    },
                    onChanged: (value) => setState(() => _status = value),
                  ),
                ],
              ),
              itemBuilder: (context, item) => ActivityIntroductionTile(
                item: item,
                companyId: companyId,
                tenantId: association.tenantId,
              ),
            ),
          ),
        ),
      );
    },
  );
}
