import '../bloc/recommendation_explanation_cubit.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/ai_markdown.dart';
import '../../domain/networking_repository.dart';

class RecommendationExplanation extends StatefulWidget {
  const RecommendationExplanation({
    super.key,
    required this.company,
    required this.need,
    required this.tenant,
    required this.partner,
    required this.snapshot,
    required this.fallback,
    this.enabled = true,
  });
  final String company, need, tenant, partner, snapshot, fallback;
  final bool enabled;
  @override
  State<RecommendationExplanation> createState() => _RecommendationExplanationState();
}

class _RecommendationExplanationState extends State<RecommendationExplanation> {
  ScrollPosition? _position;
  bool _started = false;
  late RecommendationExplanationCubit _cubit = _create();
  RecommendationExplanationCubit _create() => RecommendationExplanationCubit(
    context.read<NetworkingRepository>(),
    widget.company,
    widget.tenant,
    widget.need,
    widget.partner,
    widget.snapshot,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_visible);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_visible);
    WidgetsBinding.instance.addPostFrameCallback((_) => _visible());
  }

  @override
  void didUpdateWidget(RecommendationExplanation old) {
    super.didUpdateWidget(old);
    if (old.snapshot != widget.snapshot || old.enabled != widget.enabled) {
      _started = false;
      _cubit.close();
      _cubit = _create();
      WidgetsBinding.instance.addPostFrameCallback((_) => _visible());
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_visible);
    _cubit.close();
    super.dispose();
  }

  void _visible() {
    if (!mounted || _started || !widget.enabled) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height && top + box.size.height > 0) {
      unawaited(_load());
    }
  }

  Future<void> _load() {
    _started = true;
    return _cubit.load();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RecommendationExplanationCubit, LoadState<String>>(
        bloc: _cubit,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  state.data == null ? 'Nhận xét đối chiếu nội dung' : 'Nhận xét AI',
                  style: AppTypography.bodySemiBold.copyWith(
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            AiMarkdown(data: state.data ?? widget.fallback),
            if (state.loading) const Text('Đang bổ sung nhận xét AI…'),
            if (state.failure != null)
              TextButton(
                onPressed: state.loading ? null : _load,
                child: const Text('Thử lại nhận xét AI'),
              ),
          ],
        ),
      );
}
