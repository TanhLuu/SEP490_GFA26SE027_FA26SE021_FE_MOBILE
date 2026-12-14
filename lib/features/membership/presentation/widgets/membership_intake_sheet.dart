import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/association_summary.dart';
import '../bloc/intake_bloc.dart';
import '../workflow_messages.dart';
import 'membership_intake_association_info.dart';
import 'membership_package_offer_tile.dart';

/// Reviews an association and its offers without changing the directory's scroll position.
class MembershipIntakeSheet extends StatelessWidget {
  const MembershipIntakeSheet({super.key, required this.association});

  final AssociationSummary association;

  @override
  Widget build(BuildContext context) => BlocConsumer<IntakeBloc, IntakeState>(
    listenWhen: (previous, next) => previous.createdId != next.createdId,
    listener: (context, state) {
      if (state.tenant == association.tenantId && state.createdId != null) {
        Navigator.of(context).pop(state.createdId);
      }
    },
    builder: (context, snapshot) {
      final state = snapshot.tenant == association.tenantId
          ? snapshot
          : const IntakeState(busy: true);
      return PopScope<String>(
        canPop: !state.busy,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _IntakeSheetHeader(association: association, busy: state.busy),
              Expanded(
                child: _IntakeSheetBody(association: association, state: state),
              ),
              if (state.options != null) _IntakeSheetSubmit(state: state),
            ],
          ),
        ),
      );
    },
  );
}

class _IntakeSheetHeader extends StatelessWidget {
  const _IntakeSheetHeader({required this.association, required this.busy});

  final AssociationSummary association;
  final bool busy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screen,
      AppSpacing.s3,
      AppSpacing.s2,
      AppSpacing.s3,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              association.displayName,
              style: AppTypography.titleLarge,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Đóng',
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    ),
  );
}

class _IntakeSheetBody extends StatelessWidget {
  const _IntakeSheetBody({required this.association, required this.state});

  final AssociationSummary association;
  final IntakeState state;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.s4),
    children: [
      MembershipIntakeAssociationInfo(association: association),
      const SizedBox(height: AppSpacing.s4),
      Text('Gói hội viên', style: AppTypography.titleMedium),
      const SizedBox(height: AppSpacing.s2),
      Text(
        'Hiệp hội xem hồ sơ đã được Super Admin duyệt để chấp nhận gia nhập. '
        'Sau khi được chấp nhận, bạn chọn một gói và thanh toán.',
        style: AppTypography.bodyMedium,
      ),
      const SizedBox(height: AppSpacing.s3),
      if (state.busy) const LinearProgressIndicator(),
      if (state.failure != null) ...[
        InlineAlert(tone: AlertTone.danger, message: workflowFailure(state.failure!)),
        if (state.uncertain)
          const Text('Kiểm tra yêu cầu đã gửi trước khi tạo lại.')
        else if (state.options == null)
          OutlinedButton(
            onPressed: state.busy
                ? null
                : () => context.read<IntakeBloc>().add(IntakeLookupRequested(association.tenantId)),
            child: const Text('Thử tải lại gói hội viên'),
          ),
      ],
      if (state.options != null) ...[
        if (state.options!.packages.isEmpty)
          Text('Hiệp hội chưa công bố gói hội viên.', style: AppTypography.caption),
        for (final package in state.options!.packages) MembershipPackageOfferTile(package: package),
      ],
    ],
  );
}

/// Sends the request right away (there is no draft); the association then has 30 days to decide.
Future<void> _send(BuildContext context) async {
  final intake = context.read<IntakeBloc>();
  if (await showConfirmSheet(
    context,
    title: 'Gửi yêu cầu gia nhập?',
    message:
        'Hồ sơ doanh nghiệp đã được Super Admin duyệt sẽ được gửi tới hiệp hội. Hiệp hội xét duyệt trong 30 ngày; bạn có thể rút yêu cầu khi chưa được xét.',
    confirmLabel: 'Gửi yêu cầu',
  )) {
    intake.add(const IntakeCreateRequested());
  }
}

class _IntakeSheetSubmit extends StatelessWidget {
  const _IntakeSheetSubmit({required this.state});

  final IntakeState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screen,
      AppSpacing.s2,
      AppSpacing.screen,
      AppSpacing.s3,
    ),
    child: FilledButton(
      onPressed: state.busy || state.uncertain ? null : () => _send(context),
      child: const Text('Gửi yêu cầu gia nhập'),
    ),
  );
}
