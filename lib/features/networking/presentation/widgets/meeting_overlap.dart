import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../domain/networking_repository.dart';
import '../networking_identity.dart';

Future<bool> confirmMeetingOverlap(
  BuildContext context,
  DateTime start,
  DateTime end, {
  String? excluding,
}) async {
  String warning;
  try {
    final page = await context.read<NetworkingRepository>().meetings(
      ownCompanyId(context),
      1,
      view: 'overlap',
      from: start,
      to: end,
    );
    final conflict = page.items.where((item) => item.meetingId != excluding).firstOrNull;
    if (conflict == null) return true;
    warning =
        'Bạn đã có lịch “${conflict.title}” lúc ${when(conflict.startsAt)}. Bạn vẫn muốn tiếp tục?';
  } catch (_) {
    warning = 'Chưa kiểm tra được lịch trùng. Bạn vẫn muốn tiếp tục?';
  }
  if (!context.mounted) return false;
  return showConfirmSheet(
    context,
    title: 'Kiểm tra thời gian',
    message: warning,
    confirmLabel: 'Vẫn tiếp tục',
  );
}
