import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';
import '../widgets/personal_business_card.dart';
import '../../../../app/router/business_shell.dart';

class BusinessCardsPage extends StatelessWidget {
  const BusinessCardsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final own = ownCompanyId(context);
    final current = context.watch<CommunityScopeCubit>().state.current;
    return Scaffold(
      appBar: businessAppBar(context, AppBar(title: const Text('Danh thiếp của tôi'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          PersonalBusinessCard(companyId: own),
          if (current != null)
            BlocProvider(
              key: ValueKey(current.tenantId),
              create: (_) =>
                  CardResolveCubit(context.read<NetworkingRepository>(), own, current.tenantId),
              child: const _ResolveCardPanel(),
            )
          else
            TextButton(
              onPressed: () => context.go(intakePath),
              child: const Text('Tham gia hiệp hội để kết nối B2B'),
            ),
        ],
      ),
    );
  }
}

class _ResolveCardPanel extends StatefulWidget {
  const _ResolveCardPanel();

  @override
  State<_ResolveCardPanel> createState() => _ResolveCardPanelState();
}

class _ResolveCardPanelState extends State<_ResolveCardPanel> {
  final _token = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _token.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CardResolveCubit, CardResolveState>(
    listenWhen: (previous, current) => current.connection != null && previous.connection == null,
    listener: (context, state) =>
        context.push(networkingConnectionPath(state.connection!.connectionId)),
    builder: (context, state) {
      final cubit = context.read<CardResolveCubit>();
      final preview = state.preview;
      final own =
          preview != null && preview.companyId.toLowerCase() == ownCompanyId(context).toLowerCase();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Mở danh thiếp của doanh nghiệp khác', style: AppTypography.titleSmall),
              const Text(
                'Quét mã QR trên danh thiếp số của doanh nghiệp khác, hoặc dán mã nhận được.',
                style: AppTypography.caption,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                child: FilledButton.icon(
                  onPressed: state.busy
                      ? null
                      : () async {
                          final scanned = await QrScanner.scan(
                            context,
                            title: 'Quét danh thiếp',
                            hint: 'Hướng camera vào mã QR danh thiếp số của đối tác.',
                          );
                          if (scanned == null) return;
                          await cubit.resolve(scanned);
                        },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Quét QR danh thiếp'),
                ),
              ),
              TextField(
                controller: _token,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'Mã danh thiếp'),
              ),
              LoadingButton(
                label: 'Xem danh thiếp',
                loading: state.busy && preview == null,
                variant: LoadingButtonVariant.outline,
                onPressed: () => cubit.resolve(_token.text),
              ),
              if (preview != null) ...[
                const SizedBox(height: AppSpacing.s3),
                Text(preview.displayName, style: AppTypography.bodySemiBold),
                if (preview.positionTitle != null) Text(preview.positionTitle!),
                Text(preview.companyDisplayName),
                if (own)
                  const Text(
                    'Đây là danh thiếp của doanh nghiệp bạn.',
                    style: AppTypography.caption,
                  )
                else ...[
                  TextField(
                    controller: _reason,
                    maxLength: 4000,
                    decoration: const InputDecoration(labelText: 'Lời nhắn (không bắt buộc)'),
                  ),
                  LoadingButton(
                    label: 'Gửi lời mời kết nối',
                    loading: state.busy,
                    onPressed: () => cubit.connect(_reason.text),
                  ),
                ],
              ],
              if (state.failure != null)
                InlineAlert(
                  tone: AlertTone.danger,
                  message: networkingMessage(
                    state.failure!,
                    const CommunityCopy(
                      notFound: 'Mã danh thiếp không hợp lệ, đã bị thu hồi hoặc đã hết hạn.',
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
