import 'package:flutter/material.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/support_models.dart';
import '../support_received_image.dart';
import 'support_bubble.dart';
import 'support_view_helpers.dart';

class SupportMessageEntry extends StatelessWidget {
  const SupportMessageEntry({super.key, required this.message, required this.requestId});
  final SupportMessage message;
  final String requestId;

  static String _author(String role) => switch (role) {
    'SA' => 'Quản trị nền tảng',
    'BUSINESS' => 'Doanh nghiệp',
    'AA' => 'Hiệp hội',
    _ => 'Hệ thống',
  };

  @override
  Widget build(BuildContext context) {
    final role = message.authorRole, kind = message.kind;
    final time = supportWhen(message.createdAt);
    final company = supportOwnerCompany(context);
    final images = [
      if (company != null)
        for (final image in message.attachments)
          SupportReceivedImage(
            key: ValueKey('$company/$requestId/${image.id}'),
            companyId: company,
            requestId: requestId,
            attachmentId: image.id,
            fileName: image.fileName,
          ),
    ];
    if (role == 'SYSTEM' || kind == 'CREATED') {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(
                kind == 'CREATED' ? 'Bạn đã gửi yêu cầu · $time' : '${message.body} · $time',
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12),
              ),
            ),
          ),
          if (images.isNotEmpty)
            SupportBubble(mine: role == 'BUSINESS', time: '', children: images),
        ],
      );
    }
    return SupportBubble(
      mine: role == 'BUSINESS',
      author: role == 'BUSINESS' ? null : _author(role),
      time: time,
      children: [if (message.body.isNotEmpty) Text(message.body), ...images],
    );
  }
}
