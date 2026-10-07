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
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import '../membership_routes.dart';

String ownerCompanyId(BuildContext context) =>
    (context.read<AuthBloc>().state.access as ResolvedAccess).scopeId!;

class MembershipPage extends StatelessWidget {
  const MembershipPage({super.key, this.invitations = false});
  final bool invitations;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MembershipListCubit(
      context.read<MembershipRepository>(),
      ownerCompanyId(context),
      invitations: invitations,
    )..load(),
    child: _MembershipList(invitations: invitations),
  );
}

class _MembershipList extends StatelessWidget {
  const _MembershipList({required this.invitations});
  final bool invitations;
  Future<void> _openApplication(BuildContext context) async {
    final fields = await showRecordForm(
      context,
      title: 'Mở hồ sơ',
      fields: const [RecordField('id', 'Mã hồ sơ', required: true, kind: FieldKind.reference)],
    );
    if (fields != null && context.mounted) {
      context.push('/memberships/applications/${fields['id']}');
    }
  }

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
        appBar: AppBar(title: Text(invitations ? 'Lời mời hội viên' : 'Hội viên')),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (!invitations)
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
                    TextButton(
                      onPressed: () => _openApplication(context),
                      child: const Text('Theo dõi hồ sơ'),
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
                  title: invitations ? 'Chưa có lời mời' : 'Chưa có hội viên',
                  subtitle: 'Thông tin sẽ xuất hiện khi hiệp hội xử lý hồ sơ của doanh nghiệp.',
                ),
              for (final item in state.rows)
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
      title: 'Hiệp hội ${textOf(row, 'tenantId')}',
      status: status,
      children: [
        RecordFacts(
          row: row,
          fields: invitation
              ? const {
                  'proposedTierId': 'Hạng đề xuất',
                  'expiresAt': 'Hết hạn',
                  'createdAt': 'Ngày mời',
                }
              : const {'tierId': 'Hạng hội viên', 'startsAt': 'Bắt đầu', 'endsAt': 'Kết thúc'},
        ),
        if (!invitation)
          FilledButton(
            onPressed: () => context.push('/memberships/detail/$id'),
            child: const Text('Chi tiết'),
          )
        else ...[
          const Text('Chấp nhận lời mời tạo hồ sơ nháp để hoàn thiện và gửi xét duyệt.'),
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
                      message: 'Lời mời từ hiệp hội ${textOf(row, 'tenantId')}.',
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
  String? _tier;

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
                    _tier = null;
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
                    'Phí sẽ được hiệp hội và hệ thống thanh toán xác định khi xét duyệt. Thông tin tại đây không xác nhận miễn phí hoặc hiệp hội đang hoạt động.',
              ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Hạng mong muốn'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Để hiệp hội xét duyệt')),
                  for (final tier in jsonRows(options['tiers']))
                    DropdownMenuItem(
                      value: textOf(tier, 'tierId'),
                      child: Text(textOf(tier, 'name')),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => _tier = value == '' ? null : value),
              ),
              for (final tier in jsonRows(options['tiers']))
                RecordCard(
                  title: textOf(tier, 'name'),
                  subtitle: textOf(tier, 'description'),
                  children: [
                    for (final benefit in jsonRows(
                      options['benefits'],
                    ).where((b) => b['tierId'] == tier['tierId']))
                      Text(
                        '• ${textOf(benefit, 'benefitName')}: ${textOf(benefit, 'description')}',
                      ),
                  ],
                ),
              for (final requirement in jsonRows(options['requirements']))
                RecordCard(
                  title: textOf(requirement, 'name'),
                  subtitle:
                      '${requirement['isRequired'] == true ? 'Bắt buộc' : 'Tùy chọn'} · ${textOf(requirement, 'description')}',
                ),
              FilledButton(
                onPressed: busy || uncertain
                    ? null
                    : () => context.read<IntakeCubit>().create(_tier),
                child: const Text('Tạo hồ sơ nháp'),
              ),
            ],
          ],
        ),
      );
    },
  );
}
