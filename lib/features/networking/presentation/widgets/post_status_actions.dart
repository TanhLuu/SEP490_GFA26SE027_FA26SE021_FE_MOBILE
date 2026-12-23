part of 'post_form.dart';

/// From a shown post to the partners found for it.
class _PostSuggestionsRow extends StatelessWidget {
  const _PostSuggestionsRow({required this.post, required this.onOpen});
  final BusinessNeed post;
  final ValueChanged<BusinessNeed> onOpen;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s3),
    child: OutlinedButton.icon(
      onPressed: () => onOpen(post),
      icon: const Icon(Icons.auto_awesome_outlined),
      label: const Text('Xem gợi ý đối tác cho bài này'),
    ),
  );
}

class _PostStatusActions extends StatelessWidget {
  const _PostStatusActions({
    required this.post,
    required this.busy,
    required this.hasScope,
    required this.conflict,
    required this.onTransition,
    required this.onDelete,
  });
  final BusinessNeed post;
  final bool busy, conflict, hasScope;
  final Future<void> Function(String, String) onTransition;
  final Future<void> Function() onDelete;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DHeading('Trạng thái bài đăng'),
      if (post.status == 'PAUSED')
        DActionRow(
          icon: Icons.campaign_outlined,
          label: !hasScope
              ? 'Chọn hiệp hội và lưu trước khi công bố'
              : post.productCategory == null
              ? 'Công bố bài đăng (cần chọn danh mục)'
              : 'Công bố bài đăng',
          onTap: busy || conflict || !hasScope || post.productCategory == null
              ? null
              : () => onTransition('activate', 'Công bố'),
        ),
      if (hasScope && post.canExtendAt(DateTime.now(), defaultPostLifetimeDays))
        DActionRow(
          icon: Icons.update_rounded,
          label: 'Gia hạn hiển thị theo mặc định',
          onTap: busy || conflict
              ? null
              : () => onTransition('renew-display', 'Gia hạn theo mặc định'),
        ),
      if (post.status == 'ACTIVE')
        DActionRow(
          icon: Icons.pause_circle_outline_rounded,
          label: 'Tạm dừng',
          onTap: busy || conflict ? null : () => onTransition('pause', 'Tạm dừng'),
        ),
      if (['ACTIVE', 'PAUSED'].contains(post.status))
        DActionRow(
          icon: Icons.archive_outlined,
          label: 'Đóng bài đăng',
          danger: true,
          onTap: busy || conflict ? null : () => onTransition('close', 'Đóng'),
        ),
      // A draft was never published: it is deleted rather than closed.
      if (post.status == 'DRAFT')
        DActionRow(
          icon: Icons.delete_outline_rounded,
          label: 'Xóa bản nháp',
          danger: true,
          onTap: busy || conflict ? null : onDelete,
        ),
    ],
  );
}
