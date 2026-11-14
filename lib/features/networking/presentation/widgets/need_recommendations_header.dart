import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';

class DiscoveryNeedRecommendationsCardActions extends StatelessWidget {
  const DiscoveryNeedRecommendationsCardActions({
    super.key,
    required this.data,
    required this.cubit,
    required this.state,
  });

  final StoredRecommendations? data;
  final NeedRecommendationsCubit cubit;

  final NeedRecommendationsState state;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    final cubit = this.cubit;
    final state = this.state;
    return Row(
      children: [
        Icon(Icons.auto_awesome_rounded, size: 22, color: AppColors.link),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Đối tác AI gợi ý',
            style: AppTypography.titleLarge.copyWith(
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -.3,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Làm mới gợi ý',
          onPressed: data == null || state.busy ? null : cubit.recompute,
          icon: state.busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
