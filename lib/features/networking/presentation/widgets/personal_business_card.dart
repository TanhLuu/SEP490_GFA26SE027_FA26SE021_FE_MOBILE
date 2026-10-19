import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_cubits.dart';

class PersonalBusinessCard extends StatelessWidget {
  const PersonalBusinessCard({super.key, required this.companyId});
  final String companyId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(companyId),
    create: (_) => PersonalCardCubit(context.read<NetworkingRepository>(), companyId)..load(),
    child: BlocBuilder<PersonalCardCubit, PersonalCardState>(
      builder: (context, state) {
        final card = state.card;
        final cubit = context.read<PersonalCardCubit>();
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Danh thiếp của tôi', style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.s2),
                if (state.busy) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!),
                    onRetry: cubit.load,
                  ),
                if (card != null) ...[
                  Text(card.card.displayName, style: AppTypography.bodySemiBold),
                  Text(card.companyDisplayName),
                  if (card.qrData.isNotEmpty)
                    Center(
                      child: Semantics(
                        label: 'Mã QR danh thiếp',
                        image: true,
                        excludeSemantics: true,
                        child: ColoredBox(
                          color: Colors.white,
                          child: QrImageView(
                            key: const ValueKey('business-card-qr'),
                            data: card.qrData,
                            size: 200,
                            padding: const EdgeInsets.all(AppSpacing.s3),
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                    )
                  else
                    const InlineAlert(
                      tone: AlertTone.warning,
                      message: 'Mã danh thiếp đã bị vô hiệu hóa. Đổi mã QR để chia sẻ lại.',
                    ),
                  const Text(
                    'Thông tin lấy từ hồ sơ cá nhân và doanh nghiệp. Bạn có thể mở lại mã tại đây; chuyển hiệp hội không làm đổi danh thiếp.',
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () async {
                            final confirmed = await showConfirmSheet(
                              context,
                              title: 'Đổi mã QR danh thiếp?',
                              message: 'Các mã QR trước đó sẽ không còn sử dụng được.',
                              confirmLabel: 'Đổi mã QR',
                            );
                            if (confirmed && context.mounted) await cubit.load(rotate: true);
                          },
                    child: const Text('Đổi mã QR'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
