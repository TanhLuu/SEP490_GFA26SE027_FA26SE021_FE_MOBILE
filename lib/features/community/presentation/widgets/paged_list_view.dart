import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/community_messages.dart';

import 'failure_notice.dart';
import 'empty_notice.dart';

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

  /// Replaces the list for a 403 (for example Voting disabled by the Platform); gets the refusal for its code.
  final Widget Function(AppFailure failure)? forbiddenView;

  /// Feature-specific failure copy (for example B2B ProblemDetails codes); overrides [copy].
  final String Function(AppFailure failure)? describe;

  @override
  Widget build(BuildContext context) => BlocBuilder<PagedBloc<T>, PagedState<T>>(
    builder: (context, state) {
      final bloc = context.read<PagedBloc<T>>();
      final forbidden =
          forbiddenView != null &&
          state.failure?.category == FailureCategory.forbidden &&
          state.items.isEmpty;
      final leading = <Widget>[
        ?header,
        if (state.loading) const LinearProgressIndicator(),
        if (forbidden) forbiddenView!(state.failure!),
        if (state.failure != null && !forbidden)
          FailureNotice(
            failure: state.failure!,
            message: describe?.call(state.failure!) ?? communityMessage(state.failure!, copy),
            onRetry: () => bloc.add(PageRefreshRequested()),
          ),
        if (state.isEmpty) EmptyNotice(title: emptyTitle, message: emptyMessage),
      ];
      return RefreshIndicator(
        onRefresh: () => bloc.ask(PageRefreshRequested()),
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
              onPressed: state.loading ? null : () => bloc.add(const NextPageRequested()),
              child: const Text('Tải thêm'),
            );
          },
        ),
      );
    },
  );
}
