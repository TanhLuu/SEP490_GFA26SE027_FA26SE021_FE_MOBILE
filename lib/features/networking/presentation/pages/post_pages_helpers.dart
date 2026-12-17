import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../networking_paths.dart';

const postStatuses = {
  'DRAFT': 'Bản nháp',
  'ACTIVE': 'Đang hiển thị',
  'PAUSED': 'Tạm dừng',
  'CLOSED': 'Đã đóng',
};

/// Completes after the editor (including a repost) closes, so callers can refresh their list.
Future<void> openOwnPost(BuildContext context, String id) async {
  await context.push<Object?>('$networkingMyPostsPath/${Uri.encodeComponent(id)}');
}
