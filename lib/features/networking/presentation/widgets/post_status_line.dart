part of 'post_form.dart';

class _PostStatusLine extends StatelessWidget {
  const _PostStatusLine({required this.post});

  final BusinessNeed post;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: postStatuses[post.displayStatus] ?? post.displayStatus,
            style: TextStyle(color: dStatusColor(post.displayStatus), fontWeight: FontWeight.w600),
          ),
          if (post.expiresAt != null)
            TextSpan(text: ' · kết thúc hiển thị ${when(post.expiresAt)}'),
        ],
      ),
      style: AppTypography.bodyMedium.copyWith(fontSize: 15),
    );
  }
}
