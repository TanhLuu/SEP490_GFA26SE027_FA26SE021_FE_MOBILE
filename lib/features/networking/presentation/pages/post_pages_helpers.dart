import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../networking_paths.dart';

const postStatuses = {
  'DRAFT': 'Bản nháp',
  'ACTIVE': 'Đang hiển thị',
  'PAUSED': 'Tạm dừng',
  'CLOSED': 'Đã đóng',
};

/// Opens one of the company's own posts. Reposting a closed post comes back with the id of the new
/// draft, which then opens in place of the closed post (never back on "Đăng lại", which would
/// create yet another draft).
Future<void> openOwnPost(BuildContext context, String id) async {
  final draft = await context.push<Object?>('$networkingMyPostsPath/${Uri.encodeComponent(id)}');
  if (draft is String && context.mounted) await openOwnPost(context, draft);
}
