import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_repository.dart';
import '../../domain/event_models.dart';

import '../../../../app/router/business_shell.dart';

class EventListPage extends StatefulWidget {
  const EventListPage({super.key});
  @override
  State<EventListPage> createState() => _EventListPageState();
}

class _EventListPageState extends State<EventListPage> {
  String _view = 'upcoming';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}:$_view'),
      create: (_) => PagedBloc<EventSummary>(
        (page) => context.read<EventRepository>().events(association.tenantId, page, view: _view),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Sự kiện'))),
        body: PagedListView<EventSummary>(
          copy: eventCopy,
          header: ParticipationViewFilter(
            label: 'Lọc sự kiện',
            value: _view,
            options: const {
              'upcoming': 'Sắp diễn ra',
              'registered': 'Đăng ký của tôi',
              'past': 'Đã kết thúc / hủy',
            },
            onChanged: (value) => setState(() => _view = value),
          ),
          emptyTitle: 'Chưa có sự kiện',
          emptyMessage: 'Sự kiện hiệp hội công bố cho doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, event) => Card(
            child: ListTile(
              title: Text(
                event.title,
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${when(event.startsAt)} · ${eventStatusLabels[event.status] ?? event.status}'
                '${event.paymentRequired ? ' · Có thu phí' : ''}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(communityEventPath(event.eventId)),
            ),
          ),
        ),
      ),
    ),
  );
}
