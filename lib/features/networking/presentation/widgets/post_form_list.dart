part of 'post_form.dart';

class _PostFormList extends StatelessWidget {
  const _PostFormList({required this.post});

  final BusinessNeed? post;

  @override
  Widget build(BuildContext context) {
    final post = this.post;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      children: [
        Text(post!.title, style: AppTypography.display),
        const SizedBox(height: AppSpacing.s3),
        const Text('Đã đóng'),
        if (post.expiresAt != null) Text('Kết thúc hiển thị: ${when(post.expiresAt)}'),
        const SizedBox(height: AppSpacing.s4),
        Text(post.description),
        BusinessTradeDetails(need: post),
        const SizedBox(height: AppSpacing.s4),
        FilledButton(
          onPressed: () async {
            final draft = await context.push<String>(
              '$networkingMyPostsPath/new?copyFrom=${Uri.encodeComponent(post.businessNeedId)}',
            );
            // Leave the closed post with the saved draft; openOwnPost opens the draft in its place.
            if (draft != null && context.mounted) context.pop(draft);
          },
          child: const Text('Đăng lại'),
        ),
      ],
    );
  }
}
