import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../../core/widgets/record_widgets.dart';
import '../domain/notification_repository.dart';
import '../domain/notification_models.dart';
import 'bloc/notification_blocs.dart';
import 'bloc/mobile_push_bloc.dart';
import 'notification_routes.dart';
import 'notification_delete_action.dart';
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
    try {
      context.read<UnreadNotificationsBloc>();
      return const _BellView();
    } on ProviderNotFoundException {
      // Standalone surfaces own and dispose their fallback bloc.
    }
    return BlocProvider(
      create: (_) =>
          UnreadNotificationsBloc(repository)..add(const UnreadNotificationsStartRequested()),
      child: const _BellView(),
    );
  }
}

class _BellView extends StatelessWidget {
  const _BellView();
  @override
  Widget build(BuildContext context) => BlocBuilder<UnreadNotificationsBloc, int?>(
    builder: (context, count) {
      final unread = count ?? 0;
      return IconButton(
        tooltip: unread > 0 ? 'Thông báo, $unread chưa đọc' : 'Thông báo',
        onPressed: () => context.push(notificationsPath),
        // The count sits on the bell's top-right corner, clear of the round frame's hairline.
        icon: Badge(
          isLabelVisible: unread > 0,
          offset: const Offset(7, -7),
          label: Text(unread > 99 ? '99+' : '$unread'),
          child: const Icon(Icons.notifications_outlined),
        ),
      );
    },
  );
}

/// `/notifications`: the signed-in Business Owner's in-app inbox.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        NotificationInboxBloc(context.read<NotificationRepository>())
          ..add(const NotificationInboxStartRequested()),
    child: const _InboxView(),
  );
}

class _InboxView extends StatelessWidget {
  const _InboxView();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NotificationInboxBloc>();
    return BlocBuilder<NotificationInboxBloc, NotificationInboxState>(
      builder: (context, state) => Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Thông báo'),
            actions: [
              _MarkAllReadPill(
                onTap: state.busy || state.unreadCount == 0
                    ? null
                    : () => bloc.add(const NotificationInboxMarkAllReadRequested()),
              ),
            ],
          ),
        ),
        body: SafeArea(child: _body(context, state, bloc)),
      ),
    );
  }

  Widget _body(BuildContext context, NotificationInboxState state, NotificationInboxBloc bloc) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    if (state.failure != null && state.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: RecordError(
          failure: state.failure!,
          reload: () => bloc.add(NotificationInboxRefreshRequested()),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => bloc.ask(NotificationInboxRefreshRequested()),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        children: [
          const _MobilePushControl(),
          NotificationDeleteAction(state: state),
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
                onPressed: state.busy
                    ? null
                    : () => bloc.add(const NotificationInboxLoadMoreRequested()),
                child: const Text('Xem thêm'),
              ),
            ),
        ],
      ),
    );
  }
}

class _MarkAllReadPill extends StatelessWidget {
  const _MarkAllReadPill({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = enabled ? AppColors.onPrimary : AppColors.textPlaceholder;
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: Material(
        color: enabled ? AppColors.primary : AppColors.subtle,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.done_all_rounded, size: 16, color: foreground),
                const SizedBox(width: 4),
                Text(
                  'Đọc tất cả',
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 13, color: foreground),
                ),
              ],
            ),
          ),
        ),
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
    final sheet = !AppColors.isDark;
    final tile = ListTile(
      // Unread rows carry a green dot and a bold title; on the light page each is a white sheet.
      tileColor: AppColors.surface,
      shape: sheet
          ? RoundedRectangleBorder(
              borderRadius: AppRadius.xl,
              side: BorderSide(color: AppColors.cardBorder),
            )
          : Border(bottom: BorderSide(color: AppColors.border)),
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
            ? AppTypography.bodySemiBold.copyWith(fontSize: 15.5)
            : AppTypography.bodyLarge.copyWith(fontSize: 15.5),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(n.body, style: AppTypography.bodyMedium.copyWith(fontSize: 14)),
          const SizedBox(height: 8),
          Text(formatDateTime(n.createdAt) ?? '', style: AppTypography.caption),
        ],
      ),
      isThreeLine: true,
      onTap: () async {
        final ok = await context.read<NotificationInboxBloc>().ask(
          NotificationInboxMarkReadRequested(n),
        );
        if (ok && target != null && context.mounted) context.push(target);
      },
    );
    return sheet ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: tile) : tile;
  }
}

class _MobilePushControl extends StatelessWidget {
  const _MobilePushControl();
  @override
  Widget build(BuildContext context) {
    MobilePushBloc? push;
    try {
      push = context.read<MobilePushBloc>();
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }
    return BlocBuilder<MobilePushBloc, MobilePushStatus>(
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
                    : () => enabled
                          ? push!.add(const MobilePushDisableRequested())
                          : push!.add(const MobilePushEnableRequested()),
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
