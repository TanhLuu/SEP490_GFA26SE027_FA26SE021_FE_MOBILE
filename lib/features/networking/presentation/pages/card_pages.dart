import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

/// `/networking/cards`: the Company's digital business cards (B2B QR — not the event check-in QR).
class BusinessCardsPage extends StatelessWidget {
  const BusinessCardsPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Danh thiếp số',
    child: (context, association) {
      final own = ownCompanyId(context);
      final repository = context.read<NetworkingRepository>();
      return MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                PagedCubit<BusinessCard>((page) => repository.cards(own, page))..refresh(),
          ),
          BlocProvider(create: (_) => CardIssueCubit(repository, own)),
          BlocProvider(
            key: ValueKey(association.tenantId),
            create: (_) => CardResolveCubit(repository, own, association.tenantId),
          ),
        ],
        child: Scaffold(
          appBar: AppBar(title: const Text('Danh thiếp số')),
          body: PagedListView<BusinessCard>(
            copy: networkingCopy,
            describe: networkingMessage,
            header: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _IssuedCardPanel(),
                _IssueCardForm(),
                _ResolveCardPanel(),
                SizedBox(height: AppSpacing.s4),
                Text('Danh thiếp đã phát hành', style: AppTypography.titleSmall),
              ],
            ),
            emptyTitle: 'Chưa phát hành danh thiếp',
            emptyMessage: 'Phát hành danh thiếp để doanh nghiệp khác kết nối nhanh với bạn.',
            itemBuilder: (context, card) => Card(
              child: ListTile(
                title: Text(card.displayName),
                subtitle: Text(
                  '${card.positionTitle ?? ''}${card.positionTitle == null ? '' : ' · '}'
                  '${card.status == 'ACTIVE' ? 'Đang hiệu lực' : 'Đã thu hồi'} · ${when(card.issuedAt)}',
                ),
                trailing: card.status == 'ACTIVE'
                    ? TextButton(
                        onPressed: () async {
                          final confirmed = await showConfirmSheet(
                            context,
                            title: 'Thu hồi danh thiếp?',
                            message: 'Mã QR của danh thiếp này sẽ không còn dùng được.',
                            confirmLabel: 'Thu hồi',
                          );
                          if (!confirmed || !context.mounted) return;
                          final cubit = context.read<PagedCubit<BusinessCard>>();
                          try {
                            await repository.revokeCard(own, card.businessCardId);
                          } finally {
                            await cubit.refresh();
                          }
                        },
                        child: const Text('Thu hồi'),
                      )
                    : null,
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Shows the freshly issued card QR once; the token is never stored or shown as text.
class _IssuedCardPanel extends StatelessWidget {
  const _IssuedCardPanel();

  @override
  Widget build(BuildContext context) => BlocBuilder<CardIssueCubit, CardIssueState>(
    builder: (context, state) {
      final issued = state.issued;
      if (issued == null) return const SizedBox.shrink();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Danh thiếp: ${issued.card.displayName}', style: AppTypography.titleSmall),
              const SizedBox(height: AppSpacing.s2),
              Center(
                child: Semantics(
                  label: 'Mã QR danh thiếp',
                  image: true,
                  excludeSemantics: true,
                  child: ColoredBox(
                    color: Colors.white,
                    child: QrImageView(
                      key: const ValueKey('business-card-qr'),
                      data: issued.qrData,
                      size: 220,
                      padding: const EdgeInsets.all(AppSpacing.s3),
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
              const InlineAlert(
                tone: AlertTone.warning,
                message:
                    'Mã QR chỉ hiển thị một lần. Cho đối tác quét ngay; nếu cần mã mới, thu hồi danh thiếp và phát hành danh thiếp khác.',
              ),
              TextButton(
                onPressed: context.read<CardIssueCubit>().dismiss,
                child: const Text('Đã chia sẻ, đóng'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _IssueCardForm extends StatefulWidget {
  const _IssueCardForm();

  @override
  State<_IssueCardForm> createState() => _IssueCardFormState();
}

class _IssueCardFormState extends State<_IssueCardForm> {
  final _name = TextEditingController();
  final _title = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CardIssueCubit, CardIssueState>(
    builder: (context, state) => Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Phát hành danh thiếp', style: AppTypography.titleSmall),
            TextField(
              controller: _name,
              maxLength: 150,
              decoration: InputDecoration(labelText: 'Tên hiển thị *', errorText: _error),
            ),
            TextField(
              controller: _title,
              maxLength: 150,
              decoration: const InputDecoration(labelText: 'Chức danh (không bắt buộc)'),
            ),
            if (state.failure != null)
              InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
            LoadingButton(
              label: 'Phát hành danh thiếp',
              loading: state.busy,
              onPressed: () async {
                if (_name.text.trim().isEmpty) {
                  setState(() => _error = 'Nhập tên hiển thị trên danh thiếp.');
                  return;
                }
                setState(() => _error = null);
                final cards = context.read<PagedCubit<BusinessCard>>();
                if (await context.read<CardIssueCubit>().issue(_name.text, _title.text)) {
                  _name.clear();
                  _title.clear();
                  await cards.refresh();
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// A card code from another company: scanned with the camera, or pasted when scanning is not
/// possible. The scanned code fills the field only in memory and is resolved right away.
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
