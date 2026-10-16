import '../widgets/association_availability_notice.dart';
import '../bloc/intake_cubit.dart';
import '../bloc/association_directory_cubit.dart';
import '../workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import '../membership_routes.dart';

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
        appBar: AppBar(
          title: Text(
            applications
                ? 'Hồ sơ gia nhập'
                : invitations
                ? 'Lời mời hội viên'
                : 'Hội viên',
          ),
        ),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (!invitations && !applications)
                Wrap(
                  spacing: AppSpacing.s2,
                  children: [
                    FilledButton(
                      onPressed: () => context.push(intakePath),
                      child: const Text('Đăng ký hội viên'),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push(invitationsPath),
                      child: const Text('Lời mời'),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push(applicationsPath),
                      child: const Text('Hồ sơ gia nhập'),
                    ),
                  ],
                ),
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: cubit.load,
                  message: workflowFailure(state.failure!),
                ),
              if (!state.loading && state.rows.isEmpty && state.failure == null)
                RecordCard(
                  title: applications
                      ? 'Chưa có hồ sơ gia nhập'
                      : invitations
                      ? 'Chưa có lời mời'
                      : 'Chưa có hội viên',
                  subtitle: 'Thông tin sẽ xuất hiện khi hiệp hội xử lý hồ sơ của doanh nghiệp.',
                ),
              for (final item in state.rows)
                if (applications)
                  RecordCard(
                    title: textOf(item, 'tenantName'),
                    status: _applicationStatuses[textOf(item, 'status')] ?? textOf(item, 'status'),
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
            ],
          ),
        ),
      );
    },
  );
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
    return RecordCard(
      title: textOf(row, 'tenantName'),
      status: status,
      children: [
        AssociationAvailabilityNotice(tenantId: textOf(row, 'tenantId')),
        RecordFacts(
          row: row,
          fields: invitation
              ? const {
                  'proposedPackageName': 'Gói đề xuất',
                  'expiresAt': 'Hết hạn',
                  'createdAt': 'Ngày mời',
                }
              : const {'packageName': 'Gói hội viên', 'startsAt': 'Bắt đầu', 'endsAt': 'Kết thúc'},
        ),
        if (!invitation)
          FilledButton(
            onPressed: () => context.push('/memberships/detail/$id'),
            child: const Text('Chi tiết'),
          )
        else ...[
          const Text(
            'Chấp nhận lời mời để tạo yêu cầu gia nhập bằng hồ sơ doanh nghiệp đã được Super Admin duyệt.',
          ),
          FilledButton(
            onPressed: writable ? () => cubit.respond(id, true) : null,
            child: const Text('Chấp nhận'),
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
        create: (_) => AssociationDirectoryCubit(context.read<MembershipRepository>())..load(),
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
        appBar: AppBar(title: const Text('Đăng ký hội viên')),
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
                title: Text(textOf(association, 'displayName')),
                subtitle: textOf(association, 'shortName').isEmpty
                    ? null
                    : Text(textOf(association, 'shortName')),
                selected: state.tenant == textOf(association, 'tenantId'),
                enabled: !busy && !uncertain && !directory.loading,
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
