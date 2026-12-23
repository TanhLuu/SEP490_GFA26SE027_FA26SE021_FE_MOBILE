import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_blocs.dart';
import 'business_card_details.dart';

class PersonalBusinessCard extends StatelessWidget {
  const PersonalBusinessCard({super.key, required this.companyId});
  final String companyId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: Material(
      color: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showPersonalBusinessCard(context, companyId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.qr_code_2_rounded, size: 26, color: AppColors.textPrimary),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Danh thiếp của tôi',
                      style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text('Thông tin và mã QR của doanh nghiệp', style: AppTypography.caption),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showPersonalBusinessCard(BuildContext context, String companyId) {
  final repository = context.read<NetworkingRepository>();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider(
      create: (_) =>
          PersonalCardBloc(repository, companyId)..add(const PersonalCardLoadRequested()),
      child: const _PersonalCardSheet(),
    ),
  );
}

class _PersonalCardSheet extends StatelessWidget {
  const _PersonalCardSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: BlocBuilder<PersonalCardBloc, PersonalCardState>(
        builder: (context, state) {
          final card = state.card;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Danh thiếp của tôi', style: AppTypography.titleMedium)),
                  IconButton(
                    tooltip: 'Đóng',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s2),
              if (state.busy) const LinearProgressIndicator(),
              if (state.failure != null)
                FailureNotice(
                  failure: state.failure!,
                  message: networkingMessage(state.failure!),
                  onRetry: () =>
                      context.read<PersonalCardBloc>().add(const PersonalCardLoadRequested()),
                ),
              if (card != null) ...[
                if (card.qrData.isNotEmpty)
                  Center(
                    child: Semantics(
                      label: 'Mã QR danh thiếp',
                      image: true,
                      excludeSemantics: true,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: AppRadius.xl,
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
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
                    message: 'Danh thiếp hiện không khả dụng để quét kết nối.',
                  ),
                const Text(
                  'QR cố định của doanh nghiệp. Đối tác quét để xem hồ sơ công khai mới nhất và gửi lời mời kết nối.',
                ),
                const SizedBox(height: AppSpacing.s4),
                BusinessCardDetails(details: card.details),
              ],
            ],
          );
        },
      ),
    ),
  );
}
