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
    child: (context, association) => ParticipationPages<EventSummary>(
      view: _view,
      fetch: (view, page) =>
          context.read<EventRepository>().events(association.tenantId, page, view: view),
      builder: (context, invalidate) => Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Sự kiện'))),
        body: PagedListView<EventSummary>(
          copy: eventCopy,
          forbiddenView: (failure) => EmptyNotice(
            title: 'Sự kiện chưa khả dụng',
            message: communityMessage(failure, eventCopy),
          ),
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
              subtitle: _EventRowFacts(event: event),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(communityEventPath(event.eventId));
                if (context.mounted) invalidate();
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// Time, place and fee, then where the event stands and where the company stands, side by side.
class _EventRowFacts extends StatelessWidget {
  const _EventRowFacts({required this.event});
  final EventSummary event;

  @override
  Widget build(BuildContext context) {
    final participation = event.participation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            when(event.startsAt),
            event.eventFormat.label,
            if (event.place != null) event.place!,
            if (event.paymentRequired) 'Có thu phí',
          ].join(' · '),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Chip(
                label: Text(event.phaseAt(DateTime.now()).label),
                visualDensity: VisualDensity.compact,
              ),
              if (participation != null)
                Chip(
                  avatar: const Icon(Icons.check_circle_outline, size: 16),
                  label: Text(participation.label),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
