import '../widgets/association_availability_notice.dart';
import '../bloc/intake_cubit.dart';
import '../bloc/association_directory_cubit.dart';
import '../workflow_messages.dart';
import '../membership_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../widgets/membership_pass.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import '../membership_routes.dart';
import '../../../../app/router/business_shell.dart';

String ownerCompanyId(BuildContext context) =>
    (context.read<AuthBloc>().state.access as ResolvedAccess).scopeId!;

/// Memberships, or (with a flag) the invitations received or the join applications sent.
class MembershipPage extends StatelessWidget {
  const MembershipPage({super.key, this.invitations = false, this.applications = false});
  final bool invitations;
  final bool applications;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MembershipListCubit(
      context.read<MembershipRepository>(),
      ownerCompanyId(context),
      invitations: invitations,
      applications: applications,
    )..load(),
    child: _MembershipList(invitations: invitations, applications: applications),
  );
}

const _applicationStatuses = {
  'DRAFT': 'Bản nháp, chưa gửi',
  'SUBMITTED': 'Chờ hiệp hội duyệt',
  'APPROVED': 'Đã được chấp nhận',
  'REJECTED': 'Bị từ chối',
  'WITHDRAWN': 'Đã rút',
};

class _MembershipList extends StatelessWidget {
  const _MembershipList({required this.invitations, required this.applications});
  final bool invitations;
  final bool applications;

  @override
  Widget build(BuildContext context) => BlocConsumer<MembershipListCubit, MembershipListState>(
    listenWhen: (previous, next) =>
        previous.acceptedApplicationId != next.acceptedApplicationId &&
        next.acceptedApplicationId != null,
    listener: (context, state) =>
        context.push('/memberships/applications/${state.acceptedApplicationId}'),
    builder: (context, state) {
      final cubit = context.read<MembershipListCubit>();
      return Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Hiệp hội & gói'))),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              _MembershipNavigation(applications: applications, invitations: invitations),
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: cubit.load,
                  message: workflowFailure(state.failure!),
                ),
              if (!state.loading && state.rows.isEmpty && state.failure == null)
                AppPanel(
                  children: [
                    EmptyBlock(
                      icon: invitations ? Icons.mail_outline : Icons.groups_outlined,
                      title: applications
                          ? 'Chưa có hồ sơ gia nhập'
                          : invitations
                          ? 'Chưa có lời mời'
                          : 'Chưa tham gia hiệp hội nào',
                      message:
                          'Tìm hiệp hội phù hợp, gửi yêu cầu, chờ chấp nhận rồi chọn gói và thanh toán.',
                    ),
                  ],
                ),
              for (final item in state.rows)
                if (applications)
                  RecordCard(
                    title: textOf(item, 'tenantName'),
                    status: _applicationStatuses[textOf(item, 'status')] ?? textOf(item, 'status'),
                    statusTone: statusToneOf(textOf(item, 'status')),
                    children: [
                      Text(
                        textOf(item, 'invitationId').isEmpty
                            ? 'Tự đăng ký'
                            : 'Từ lời mời của hiệp hội',
                      ),
                      FilledButton(
                        onPressed: () => context.push(
                          '/memberships/applications/${textOf(item, 'applicationId')}',
                        ),
                        child: const Text('Chi tiết'),
                      ),
                    ],
                  )
                else
                  _MemberRow(item: item, invitation: invitations, state: state),
              if (state.hasMore)
                TextButton(
                  onPressed: state.loading || state.busy ? null : () => cubit.load(more: true),
                  child: const Text('Tải thêm'),
                ),
              const SizedBox(height: AppSpacing.s2),
              const _FindAssociationTile(),
            ],
          ),
        ),
      );
    },
  );
}

class _MembershipNavigation extends StatelessWidget {
  const _MembershipNavigation({required this.applications, required this.invitations});
  final bool applications, invitations;

  @override
  Widget build(BuildContext context) {
    final selected = applications
        ? 1
        : invitations
        ? 2
        : 0;
    final destinations = [
      (membershipsPath, 'Đã tham gia'),
      (applicationsPath, 'Yêu cầu'),
      (invitationsPath, 'Lời mời'),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          for (final (index, destination) in destinations.indexed)
            Expanded(
              child: Semantics(
                selected: selected == index,
                button: true,
                child: InkWell(
                  onTap: selected == index ? null : () => context.go(destination.$1),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: selected == index ? AppColors.primary : AppColors.border,
                          width: selected == index ? 2 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      destination.$2,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySemiBold.copyWith(
                        color: selected == index ? AppColors.textPrimary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.item, required this.invitation, required this.state});
  final Json item;
  final bool invitation;
  final MembershipListState state;
  @override
  Widget build(BuildContext context) {
    final row = invitation ? jsonObject(item['invitation']) : item;
    final status = invitation ? textOf(item, 'effectiveStatus') : textOf(row, 'status');
    final id = textOf(row, invitation ? 'invitationId' : 'membershipId');
    final writable = !state.busy && !state.loading && !state.reloadRequired && status == 'PENDING';
    final cubit = context.read<MembershipListCubit>();
    if (!invitation) {
      return MembershipPass(
        associationName: textOf(row, 'tenantName'),
        statusLabel: membershipStatusLabels[status] ?? status,
        active: status == 'ACTIVE',
        stub: Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AssociationAvailabilityNotice(tenantId: textOf(row, 'tenantId')),
              Text(
                textOf(row, 'packageName').isEmpty ? 'Chưa chọn gói' : textOf(row, 'packageName'),
                style: AppTypography.bodySemiBold,
              ),
              const SizedBox(height: 8),
              Text(
                'Kỳ hiện tại: ${factValue('currentTermStartsAt', row['currentTermStartsAt']).split(' ').first} – ${factValue('currentTermEndsAt', row['currentTermEndsAt']).split(' ').first}',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.s3),
              OutlinedButton(
                onPressed: () => context.push('/memberships/detail/$id'),
                child: Text(membershipNextSteps[status] ?? 'Quản lý hội viên'),
              ),
            ],
          ),
        ),
      );
    }
    return RecordCard(
      title: textOf(row, 'tenantName'),
      status: invitation
          ? ({
                  'PENDING': 'Chờ phản hồi',
                  'ACCEPTED': 'Đã chấp nhận',
                  'DECLINED': 'Đã từ chối',
                  'EXPIRED': 'Hết hạn',
                  'CANCELLED': 'Đã hủy',
                }[status] ??
                status)
          : membershipStatusLabels[status] ?? status,
      statusTone: statusToneOf(status),
      children: [
        AssociationAvailabilityNotice(tenantId: textOf(row, 'tenantId')),
        RecordFacts(
          row: row,
          fields: invitation
              ? const {'expiresAt': 'Hết hạn', 'createdAt': 'Ngày mời'}
              : const {'packageName': 'Gói hội viên', 'startsAt': 'Bắt đầu', 'endsAt': 'Kết thúc'},
        ),
        if (!invitation)
          FilledButton(
            onPressed: () => context.push('/memberships/detail/$id'),
            child: Text(membershipNextSteps[status] ?? 'Xem chi tiết'),
          )
        else ...[
          const Text(
            'Chấp nhận lời mời để gửi yêu cầu gia nhập bằng hồ sơ doanh nghiệp đã được Super Admin duyệt.',
          ),
          FilledButton(
            onPressed: !writable
                ? null
                : () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Chấp nhận lời mời?',
                      message:
                          'Gửi hồ sơ doanh nghiệp đã được Super Admin duyệt tới hiệp hội. Sau khi được chấp nhận, bạn chọn gói và thanh toán.',
                      confirmLabel: 'Chấp nhận và gửi yêu cầu',
                    )) {
                      await cubit.respond(id, true);
                    }
                  },
            child: const Text('Chấp nhận và gửi yêu cầu'),
          ),
          TextButton(
            onPressed: !writable
                ? null
                : () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Từ chối lời mời?',
                      message: 'Lời mời từ ${textOf(row, 'tenantName')}.',
                      confirmLabel: 'Từ chối',
                    )) {
                      await cubit.respond(id, false);
                    }
                  },
            child: const Text('Từ chối'),
          ),
        ],
      ],
    );
  }
}

class MembershipIntakePage extends StatelessWidget {
  const MembershipIntakePage({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => IntakeCubit(context.read<MembershipRepository>(), ownerCompanyId(context)),
      ),
      BlocProvider(
        create: (_) => AssociationDirectoryCubit(
          context.read<MembershipRepository>(),
          companyId: ownerCompanyId(context),
        )..load(),
      ),
    ],
    child: const _MembershipIntakeForm(),
  );
}

class _MembershipIntakeForm extends StatefulWidget {
  const _MembershipIntakeForm();
  @override
  State<_MembershipIntakeForm> createState() => _MembershipIntakePageState();
}

class _MembershipIntakePageState extends State<_MembershipIntakeForm> {
  final _search = TextEditingController();

  String? _selectedName;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<IntakeCubit, IntakeState>(
    listener: (context, state) {
      if (state.createdId != null) context.go('/memberships/applications/${state.createdId}');
    },
    builder: (context, state) {
      final directory = context.watch<AssociationDirectoryCubit>().state;
      final options = state.options;
      final busy = state.busy;
      final uncertain = state.uncertain;
      final error = state.failure == null ? null : workflowFailure(state.failure!);
      return Scaffold(
        appBar: AppBar(title: const Text('Tìm hiệp hội để tham gia')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            TextField(
              controller: _search,
              enabled: !busy && !uncertain && !directory.loading,
              decoration: const InputDecoration(
                labelText: 'Tìm hiệp hội',
                helperText: 'Chỉ hiển thị hiệp hội đang hoạt động.',
              ),
              maxLength: 200,
              onSubmitted: (_) =>
                  context.read<AssociationDirectoryCubit>().load(search: _search.text),
            ),
            OutlinedButton(
              onPressed: busy || uncertain || directory.loading
                  ? null
                  : () => context.read<AssociationDirectoryCubit>().load(search: _search.text),
              child: const Text('Tìm hiệp hội'),
            ),
            if (directory.loading) const LinearProgressIndicator(),
            if (directory.failure != null)
              RecordError(
                failure: directory.failure!,
                message: workflowFailure(directory.failure!),
                reload: () =>
                    context.read<AssociationDirectoryCubit>().load(more: directory.page > 0),
              ),
            if (directory.loaded &&
                !directory.loading &&
                directory.failure == null &&
                directory.items.isEmpty)
              const InlineAlert(message: 'Không tìm thấy hiệp hội đang hoạt động phù hợp.'),
            for (final association in directory.items)
              ListTile(
                title: Text(textOf(association, 'displayName'), style: AppTypography.titleSmall),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.lg,
                  side: BorderSide(
                    color: state.tenant == textOf(association, 'tenantId')
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                tileColor: AppColors.surface,
                selectedTileColor: AppColors.primarySubtle,
                subtitle: association['relationship'] != null
                    ? Text(
                        jsonObject(association['relationship'])['membershipId'] != null
                            ? (membershipStatusLabels[textOf(
                                    jsonObject(association['relationship']),
                                    'membershipStatus',
                                  )] ??
                                  'Đã tham gia')
                            : jsonObject(association['relationship'])['applicationStatus'] ==
                                  'DRAFT'
                            ? 'Có yêu cầu chưa gửi'
                            : 'Đang chờ hiệp hội duyệt',
                      )
                    : textOf(association, 'shortName').isEmpty
                    ? null
                    : Text(textOf(association, 'shortName')),
                // Shown only when the platform approved the association's legal dossier.
                trailing: textOf(association, 'legalVerifiedAt').isEmpty
                    ? null
                    : const StatusBadge(label: 'Đã xác minh', tone: StatusTone.success),
                selected: state.tenant == textOf(association, 'tenantId'),
                enabled:
                    !busy &&
                    !uncertain &&
                    !directory.loading &&
                    association['relationship'] == null,
                onTap: () {
                  setState(() {
                    _selectedName = textOf(association, 'displayName');
                  });
                  context.read<IntakeCubit>().clear();
                  context.read<IntakeCubit>().lookup(textOf(association, 'tenantId'));
                },
              ),
            if (directory.hasMore)
              TextButton(
                onPressed: directory.loading || busy || uncertain
                    ? null
                    : () => context.read<AssociationDirectoryCubit>().load(more: true),
                child: const Text('Tải thêm hiệp hội'),
              ),
            if (_selectedName != null && options != null)
              Text(
                'Hiệp hội đã chọn: $_selectedName',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) InlineAlert(tone: AlertTone.danger, message: error),
            if (options != null) ...[
              const InlineAlert(
                message:
                    'Hiệp hội xem hồ sơ Super Admin đã duyệt để chấp nhận gia nhập. Sau đó bạn chọn gói hội viên và thanh toán.',
              ),
              for (final package in jsonRows(options['packages']))
                RecordCard(
                  title: textOf(package, 'name'),
                  subtitle: textOf(package, 'description'),
                  children: [
                    RecordFacts(
                      row: package,
                      fields: const {'price': 'Giá mỗi kỳ', 'billingCycle': 'Chu kỳ'},
                    ),
                  ],
                ),
              FilledButton(
                onPressed: busy || uncertain ? null : () => context.read<IntakeCubit>().create(),
                child: const Text('Tạo yêu cầu gia nhập nháp'),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Dashed tile at the end of the list: find an association and send a join request.
class _FindAssociationTile extends StatelessWidget {
  const _FindAssociationTile();

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.xl,
      side: BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push(intakePath),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tìm hiệp hội để tham gia', style: AppTypography.bodySemiBold),
                  Text(
                    'Tìm hiệp hội phù hợp và gửi yêu cầu gia nhập.',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
