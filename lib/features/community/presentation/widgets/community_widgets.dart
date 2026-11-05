import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

/// Server-side list views; a changed value is used to reset the owning paged list.
class ParticipationViewFilter extends StatelessWidget {
  const ParticipationViewFilter({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label, value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: DropdownButtonFormField<String>(
      isExpanded: true,
      itemHeight: null,
      isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in options.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (next) {
        if (next != null && next != value) onChanged(next);
      },
    ),
  );
}

/// Builds [child] for the association currently selected in the Community scope, or the loading,
/// failure and "no membership" states. Pages never take a tenant from user input or the URL.
class CommunityScopeGate extends StatelessWidget {
  const CommunityScopeGate({super.key, required this.title, required this.child});
  final String title;
  final Widget Function(BuildContext context, CommunityAssociation association) child;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.current;
      if (current != null) {
        return KeyedSubtree(key: ValueKey(current.tenantId), child: child(context, current));
      }
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (scope.loading) const LinearProgressIndicator(),
            if (scope.failure != null)
              FailureNotice(
                failure: scope.failure!,
                message: communityMessage(scope.failure!),
                onRetry: context.read<CommunityScopeCubit>().load,
              ),
            if (!scope.loading && scope.failure == null)
              const EmptyNotice(
                title: 'Doanh nghiệp chưa tham gia hiệp hội nào',
                message: 'Hoạt động cộng đồng hiển thị theo hiệp hội mà doanh nghiệp là hội viên.',
              ),
          ],
        ),
      );
    },
  );
}

class FailureNotice extends StatelessWidget {
  const FailureNotice({super.key, required this.failure, required this.message, this.onRetry});
  final AppFailure failure;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineAlert(tone: AlertTone.danger, message: message),
      if (onRetry != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
        ),
    ],
  );
}

class EmptyNotice extends StatelessWidget {
  const EmptyNotice({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
    padding: const EdgeInsets.all(AppSpacing.s6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.xl,
      border: Border.all(color: AppColors.border),
      boxShadow: [AppColors.cardShadowSoft],
    ),
    child: Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: AppColors.primarySubtle, borderRadius: AppRadius.xl),
          child: Icon(Icons.explore_outlined, color: AppColors.primaryDeep, size: 30),
        ),
        const SizedBox(height: AppSpacing.s4),
        Semantics(
          header: true,
          child: Text(title, style: AppTypography.titleSmall, textAlign: TextAlign.center),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(message, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
      ],
    ),
  );
}

/// Server-paged list with pull-to-refresh, load more, and loading / empty / error states.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.copy,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.itemBuilder,
    this.header,
    this.forbiddenView,
    this.describe,
  });
  final CommunityCopy copy;
  final String emptyTitle;
  final String emptyMessage;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? header;

  /// Replaces the list for a 403 (for example Voting disabled by the Platform).
  final Widget? forbiddenView;

  /// Feature-specific failure copy (for example B2B ProblemDetails codes); overrides [copy].
  final String Function(AppFailure failure)? describe;

  @override
  Widget build(BuildContext context) => BlocBuilder<PagedCubit<T>, PagedState<T>>(
    builder: (context, state) {
      final cubit = context.read<PagedCubit<T>>();
      final forbidden =
          forbiddenView != null &&
          state.failure?.category == FailureCategory.forbidden &&
          state.items.isEmpty;
      final leading = <Widget>[
        ?header,
        if (state.loading) const LinearProgressIndicator(),
        if (forbidden) forbiddenView!,
        if (state.failure != null && !forbidden)
          FailureNotice(
            failure: state.failure!,
            message: describe?.call(state.failure!) ?? communityMessage(state.failure!, copy),
            onRetry: cubit.refresh,
          ),
        if (state.isEmpty) EmptyNotice(title: emptyTitle, message: emptyMessage),
      ];
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screen),
          itemCount: leading.length + state.items.length + (state.hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index < leading.length) return leading[index];
            final itemIndex = index - leading.length;
            if (itemIndex < state.items.length) {
              return itemBuilder(context, state.items[itemIndex]);
            }
            return TextButton(
              onPressed: state.loading ? null : cubit.loadMore,
              child: const Text('Tải thêm'),
            );
          },
        ),
      );
    },
  );
}

/// Status shown as text inside a chip, so meaning never depends on color alone.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Chip(label: Text(label), visualDensity: VisualDensity.compact),
  );
}

String when(DateTime? value) => formatDateTime(value) ?? '—';
