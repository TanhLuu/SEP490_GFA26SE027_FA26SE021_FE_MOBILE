import '../../../../core/bloc/load_bloc.dart';
import '../bloc/home_upcoming_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../membership/domain/membership_record.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../community/domain/community_repository.dart';
import '../../../event/domain/event_repository.dart';

import '../pages/business_home_page_helpers.dart';
import 'business_home_upcoming_list.dart';

/// "Sắp tới" (design D): the events and open votes of the association in view and the end of
/// each membership term, in date order, each with its day on the left.
class BusinessHomeUpcoming extends StatelessWidget {
  const BusinessHomeUpcoming({super.key, required this.memberships});
  final List<MembershipRecord> memberships;

  static T? _maybe<T>(BuildContext context) {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  List<BusinessHomeUpcomingItem> _terms() => [
    for (final member in memberships)
      if (DateTime.tryParse(member.currentTermEndsAt ?? '') case final ends?)
        (
          date: ends.toLocal(),
          title: '${member.tenantName} hết hạn',
          detail: [
            if (member.packageName.isNotEmpty) member.packageName,
            'gia hạn để giữ quyền lợi',
          ].join(' · '),
          flag: null,
          path: '/memberships/detail/${member.membershipId}',
        )
      else if (member.status == 'PENDING_FEE')
        (
          date: null,
          title: member.tenantName,
          detail: 'Đã được chấp nhận',
          flag: 'chọn gói và thanh toán',
          path: '/memberships/detail/${member.membershipId}',
        ),
  ];

  @override
  Widget build(BuildContext context) {
    CommunityScopeBloc? scope;
    try {
      scope = context.watch<CommunityScopeBloc>();
    } on ProviderNotFoundException {
      scope = null;
    }
    final tenantId = scope?.state.current?.tenantId;
    final events = _maybe<EventRepository>(context);
    final community = _maybe<CommunityRepository>(context);
    final terms = _terms();
    if (tenantId == null || events == null || community == null) {
      return BusinessHomeUpcomingList(items: terms, loading: false);
    }
    return BlocProvider(
      key: ValueKey(tenantId),
      create: (_) => HomeUpcomingBloc(events, community, tenantId)..add(LoadRequested()),
      child: BlocBuilder<HomeUpcomingBloc, LoadState<List<BusinessHomeUpcomingItem>>>(
        builder: (context, state) =>
            BusinessHomeUpcomingList(items: [...?state.data, ...terms], loading: state.loading),
      ),
    );
  }
}
