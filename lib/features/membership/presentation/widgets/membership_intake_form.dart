import '../../../../core/widgets/d_list.dart';
import '../../domain/membership_repository.dart';
import '../bloc/intake_bloc.dart';
import '../bloc/association_directory_bloc.dart';
import '../workflow_messages.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/inline_alert.dart';

import 'membership_directory_row.dart';
import 'membership_intake_sheet.dart';
part 'membership_directory_results.dart';

class MembershipIntakeForm extends StatefulWidget {
  const MembershipIntakeForm({super.key});
  @override
  State<MembershipIntakeForm> createState() => _MembershipIntakePageState();
}

class _MembershipIntakePageState extends State<MembershipIntakeForm> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  bool _sheetOpen = false;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _find({bool debounce = false}) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<AssociationDirectoryBloc>().add(
      AssociationDirectoryLoadRequested(search: _search.text, debounce: debounce),
    );
  }

  Future<void> _select(AssociationSummary association) async {
    final intake = context.read<IntakeBloc>();
    if (_sheetOpen || intake.state.busy || intake.state.uncertain) return;
    final repository = context.read<MembershipRepository>();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sheetOpen = true);
    intake.add(const IntakeClearRequested());
    intake.add(IntakeLookupRequested(association.tenantId));
    final applicationId = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: AppRadius.xxl.topLeft),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => RepositoryProvider<MembershipRepository>.value(
        value: repository,
        child: BlocProvider.value(
          value: intake,
          child: FractionallySizedBox(
            heightFactor: .85,
            child: MembershipIntakeSheet(association: association),
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _sheetOpen = false);
    if (applicationId == null) return;
    // The request is already with the association: stay on the directory and say until when it reviews.
    final expiresAt = intake.state.createdExpiresAt;
    _find();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          expiresAt == null || expiresAt.isEmpty
              ? 'Đã gửi yêu cầu gia nhập. Hiệp hội sẽ xét duyệt trong 30 ngày.'
              : 'Đã gửi yêu cầu gia nhập. Hiệp hội xét duyệt trước hết ngày ${displayDay(expiresAt)}.',
        ),
        action: SnackBarAction(
          label: 'Xem yêu cầu',
          onPressed: () => context.push('/memberships/applications/$applicationId'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<IntakeBloc, IntakeState>(
    builder: (context, state) {
      final directory = context.watch<AssociationDirectoryBloc>().state;
      final locked = state.busy || state.uncertain || _sheetOpen;
      return Scaffold(
        appBar: dLargeTitleBar(''),
        body: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Tìm hiệp hội',
                style: AppTypography.brandTitle.copyWith(fontSize: 34, letterSpacing: -.8),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Các hiệp hội đang hoạt động trên BizConnect. Chọn một hiệp hội để xem gói hội viên '
              'và gửi yêu cầu gia nhập.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: 16),
            _AssociationSearchField(search: _search, locked: locked, find: _find),
            const SizedBox(height: 18),
            _MembershipDirectoryResults(
              directory: directory,
              selected: state.tenant,
              locked: locked || directory.loading,
              onSelect: _select,
            ),
            if (state.uncertain) ...[
              const SizedBox(height: 12),
              const InlineAlert(
                tone: AlertTone.warning,
                message:
                    'Chưa xác định được kết quả tạo yêu cầu. Kiểm tra yêu cầu đã gửi trước khi tiếp tục.',
              ),
              TextButton(
                onPressed: () => context.go('/memberships/applications'),
                child: const Text('Xem yêu cầu đã gửi'),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _LoadMoreAssociationsButton extends StatelessWidget {
  const _LoadMoreAssociationsButton({required this.locked});

  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: locked
            ? null
            : () => context.read<AssociationDirectoryBloc>().add(
                const AssociationDirectoryLoadRequested(more: true),
              ),
        child: const Text('Tải thêm hiệp hội'),
      ),
    );
  }
}

class _AssociationSearchField extends StatelessWidget {
  const _AssociationSearchField({required this.search, required this.locked, required this.find});

  final TextEditingController search;
  final bool locked;
  final void Function({bool debounce}) find;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: search,
      enabled: !locked,
      maxLength: 200,
      buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Tên hiệp hội, tên viết tắt hoặc tên miền phụ',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Tìm',
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: locked ? null : find,
        ),
        filled: true,
        fillColor: AppColors.subtle,
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.md,
          borderSide: BorderSide.none,
        ),
        disabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.md,
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: (_) => find(debounce: true),
      onSubmitted: (_) => find(),
    );
  }
}
