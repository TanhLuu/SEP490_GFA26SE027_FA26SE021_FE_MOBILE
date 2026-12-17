import '../widgets/connection_invitation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_blocs.dart';
import '../networking_paths.dart';
import '../networking_identity.dart';
import '../widgets/personal_business_card.dart';
import '../widgets/business_card_details.dart';
import '../../../../app/router/business_shell.dart';

class BusinessCardsPage extends StatelessWidget {
  const BusinessCardsPage({super.key, this.scan = false});

  /// Opened by "Quét mã": the camera starts at once.
  final bool scan;
  @override
  Widget build(BuildContext context) {
    final own = ownCompanyId(context);
    final current = context.watch<CommunityScopeBloc>().state.current;
    return Scaffold(
      appBar: businessAppBar(context, AppBar(title: const Text('Danh thiếp'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          PersonalBusinessCard(companyId: own),
          if (current != null)
            BlocProvider(
              key: ValueKey(current.tenantId),
              create: (_) =>
                  CardResolveBloc(context.read<NetworkingRepository>(), own, current.tenantId),
              child: _ResolveCardPanel(scanOnOpen: scan),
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
  const _ResolveCardPanel({this.scanOnOpen = false});
  final bool scanOnOpen;

  @override
  State<_ResolveCardPanel> createState() => _ResolveCardPanelState();
}

class _ResolveCardPanelState extends State<_ResolveCardPanel> {
  @override
  void initState() {
    super.initState();
    if (widget.scanOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan(opening: true));
    }
  }

  /// Scans a partner's card QR and resolves it into the card and the way to connect.
  Future<void> _scan({bool opening = false}) async {
    final bloc = context.read<CardResolveBloc>();
    final scanned = await QrScanner.scan(
      context,
      title: 'Quét danh thiếp',
      hint: 'Hướng camera vào mã QR danh thiếp số của đối tác.',
    );
    if (!mounted) return;
    if (scanned == null) {
      // Opened straight into the camera ("Quét mã"): going back returns to where it came from,
      // not to the card page underneath.
      if (opening && context.canPop()) context.pop();
      return;
    }
    await bloc.ask(CardResolveResolveRequested(scanned));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CardResolveBloc, CardResolveState>(
    listenWhen: (previous, current) => current.connection != null && previous.connection == null,
    listener: (context, state) {
      final connection = state.connection!;
      // Same confirmation as the profile's connect button (MSG54), kept visible across the push.
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            connection.status == 'PENDING'
                ? 'Đã gửi lời mời kết nối.'
                : 'Hai doanh nghiệp đã có kết nối.',
          ),
        ),
      );
      context.push(networkingConnectionPath(connection.connectionId));
    },
    builder: (context, state) {
      final bloc = context.read<CardResolveBloc>();
      final preview = state.preview;
      final own =
          preview != null && preview.companyId.toLowerCase() == ownCompanyId(context).toLowerCase();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Mở danh thiếp của doanh nghiệp khác', style: AppTypography.titleSmall),
              Text(
                'Quét mã QR trên danh thiếp số của doanh nghiệp khác để xem thông tin và kết nối.',
                style: AppTypography.caption,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                child: FilledButton(
                  onPressed: state.busy ? null : _scan,
                  child: const Text('Quét QR danh thiếp'),
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: AppSpacing.s3),
                BusinessCardDetails(details: preview),
                if (own)
                  Text('Đây là danh thiếp của doanh nghiệp bạn.', style: AppTypography.caption)
                else ...[
                  LoadingButton(
                    label: 'Kết nối',
                    loading: state.busy,
                    onPressed: () async {
                      final tenant = context.read<CommunityScopeBloc>().state.current?.tenantId;
                      if (tenant == null) return;
                      final invite = await confirmConnection(
                        context,
                        target: preview.companyId,
                        tenantId: tenant,
                      );
                      if (invite == null || !context.mounted || bloc.state.preview != preview) {
                        return;
                      }
                      bloc.add(
                        CardResolveConnectRequested(invite.reason ?? '', tenantId: invite.tenantId),
                      );
                    },
                  ),
                ],
              ],
              if (state.failure != null)
                InlineAlert(
                  tone: AlertTone.danger,
                  message: networkingMessage(
                    state.failure!,
                    const CommunityCopy(
                      notFound: 'QR không hợp lệ hoặc doanh nghiệp hiện không khả dụng.',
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
