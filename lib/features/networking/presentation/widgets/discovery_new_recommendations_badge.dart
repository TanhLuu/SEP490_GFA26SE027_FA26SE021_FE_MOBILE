import '../bloc/new_recommendations_bloc.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_repository.dart';

import '../networking_identity.dart';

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
        builder: (context, state) => state.count == 0
            ? const SizedBox.shrink()
            : Semantics(
                label: '${state.count} gợi ý mới',
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.danger, borderRadius: AppRadius.pill),
                  child: Text(
                    state.count > 99 ? '99+' : '${state.count}',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
      );
}
