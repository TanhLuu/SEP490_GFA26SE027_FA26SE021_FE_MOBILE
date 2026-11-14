import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../../core/widgets/record_widgets.dart';
import '../domain/notification_repository.dart';
import '../domain/notification_models.dart';
import 'bloc/notification_cubits.dart';
import 'bloc/mobile_push_cubit.dart';
import 'notification_routes.dart';
import '../../../app/router/business_shell.dart';

NotificationRepository? _repository(BuildContext context) {
  try {
    return context.read<NotificationRepository>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// App-bar bell with the unread badge; hidden when notifications are not configured.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = _repository(context);
    if (repository == null) return const SizedBox.shrink();
    return BlocProvider(
      create: (_) => UnreadNotificationsCubit(repository)..start(),
      child: BlocBuilder<UnreadNotificationsCubit, int?>(
        builder: (context, count) {
          final unread = count ?? 0;
          return IconButton(
            tooltip: unread > 0 ? 'Thông báo, $unread chưa đọc' : 'Thông báo',
            onPressed: () => context.push(notificationsPath),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text(unread > 99 ? '99+' : '$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
          );
        },
      ),
    );
  }
}

/// `/notifications`: the signed-in Business Owner's in-app inbox.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotificationInboxCubit(context.read<NotificationRepository>())..start(),
    child: const _InboxView(),
  );
}

class _InboxView extends StatelessWidget {
  const _InboxView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationInboxCubit>();
    return BlocBuilder<NotificationInboxCubit, NotificationInboxState>(
      builder: (context, state) => Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Thông báo'),
            actions: [
              TextButton(
                onPressed: state.busy || state.unreadCount == 0 ? null : cubit.markAllRead,
                child: const Text('Đọc tất cả'),
              ),
            ],
          ),
        ),
        body: SafeArea(child: _body(context, state, cubit)),
      ),
    );
  }

  Widget _body(BuildContext context, NotificationInboxState state, NotificationInboxCubit cubit) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    if (state.failure != null && state.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: RecordError(failure: state.failure!, reload: cubit.refresh),
      );
    }
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        children: [
          const _MobilePushControl(),
          if (state.actionFailure != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: InlineAlert(
                tone: AlertTone.danger,
                message: failureMessage(state.actionFailure!),
              ),
            ),
          if (state.items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Text('Chưa có thông báo.', textAlign: TextAlign.center),
            ),
          for (final n in state.items) _NotificationTile(notification: n),
          if (state.hasMore)
            Center(
              child: TextButton(
                onPressed: state.busy ? null : cubit.loadMore,
                child: const Text('Xem thêm'),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});
  final InAppNotification notification;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final target = notificationTarget(n);
    return ListTile(
      // A plain list: unread rows carry a green dot and a bold title (design D).
      tileColor: AppColors.surface,
      shape: Border(bottom: BorderSide(color: AppColors.border)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Icon(
        Icons.circle,
        size: 10,
        color: n.unread ? AppColors.link : Colors.transparent,
        semanticLabel: n.unread ? 'Chưa đọc' : null,
      ),
      minLeadingWidth: 10,
      title: Text(
        n.title,
        style: n.unread
            ? AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600)
            : AppTypography.bodyLarge,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(n.body, style: AppTypography.bodyMedium),
          const SizedBox(height: 8),
          Text(formatDateTime(n.createdAt) ?? '', style: AppTypography.caption),
        ],
      ),
      isThreeLine: true,
      onTap: () async {
        final ok = await context.read<NotificationInboxCubit>().markRead(n);
        if (ok && target != null && context.mounted) context.push(target);
      },
    );
  }
}

class _MobilePushControl extends StatelessWidget {
  const _MobilePushControl();
  @override
  Widget build(BuildContext context) {
    MobilePushCubit? push;
    try {
      push = context.read<MobilePushCubit>();
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }
    return BlocBuilder<MobilePushCubit, MobilePushStatus>(
      bloc: push,
      builder: (context, state) {
        if (state == MobilePushStatus.unavailable) return const SizedBox.shrink();
        final enabled = state == MobilePushStatus.enabled;
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: AppSpacing.s2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                enabled
                    ? 'Đang nhận thông báo trên điện thoại này.'
                    : 'Bật thông báo để biết khi có cập nhật mới ngay cả khi không mở ứng dụng.',
              ),
              if (state == MobilePushStatus.denied)
                const Text(
                  'Bạn chưa cho phép thông báo. Có thể bật quyền trong Cài đặt ứng dụng của Android.',
                ),
              if (state == MobilePushStatus.failed)
                const Text('Chưa kết nối được thông báo. Bạn có thể thử lại.'),
              TextButton(
                onPressed: state == MobilePushStatus.enabling
                    ? null
                    : () => enabled ? push!.disable() : push!.enable(),
                child: Text(
                  state == MobilePushStatus.enabling
                      ? 'Đang kết nối…'
                      : enabled
                      ? 'Tắt thông báo trên thiết bị'
                      : 'Bật thông báo trên thiết bị',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
