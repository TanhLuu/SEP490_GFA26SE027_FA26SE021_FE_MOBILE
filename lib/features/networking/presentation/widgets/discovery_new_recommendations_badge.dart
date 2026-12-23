import '../bloc/new_recommendations_bloc.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_repository.dart';

import '../networking_identity.dart';
import 'count_badge.dart';

/// In-app notification badge: partners suggested for the Company's needs and not seen yet.
/// Re-read every minute while the hub is shown; a failed read keeps the previous value.
class DiscoveryNewRecommendationsBadge extends StatefulWidget {
  const DiscoveryNewRecommendationsBadge({super.key, required this.tenantId});
  final String tenantId;

  @override
  State<DiscoveryNewRecommendationsBadge> createState() => _NewRecommendationsBadgeState();
}

class _NewRecommendationsBadgeState extends State<DiscoveryNewRecommendationsBadge> {
  late final _bloc = NewRecommendationsBloc(
    context.read<NetworkingRepository>(),
    ownCompanyId(context),
    widget.tenantId,
  )..add(const NewRecommendationsStartRequested());
  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  // New suggestions as a small count on the tool's icon; nothing when there are none.
  Widget build(BuildContext context) =>
      BlocBuilder<NewRecommendationsBloc, NewRecommendationsState>(
        bloc: _bloc,
        builder: (context, state) => CountBadge(count: state.count, label: 'gợi ý mới'),
      );
}
