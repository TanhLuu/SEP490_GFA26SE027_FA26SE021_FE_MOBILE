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
import '../../../../core/widgets/inline_alert.dart';

import 'membership_directory_row.dart';
import 'membership_package_offer_tile.dart';
part 'membership_directory_results.dart';

class MembershipIntakeForm extends StatefulWidget {
  const MembershipIntakeForm({super.key});
  @override
  State<MembershipIntakeForm> createState() => _MembershipIntakePageState();
}

class _MembershipIntakePageState extends State<MembershipIntakeForm> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  String? _selectedName;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _find() => context.read<AssociationDirectoryBloc>().add(
    AssociationDirectoryLoadRequested(search: _search.text),
  );

  void _select(AssociationSummary association) {
    setState(() => _selectedName = association.displayName);
    context.read<IntakeBloc>().add(const IntakeClearRequested());
    context.read<IntakeBloc>().add(IntakeLookupRequested(association.tenantId));
  }

  void _changed(BuildContext context, IntakeState state) {
    if (state.createdId != null) context.go('/memberships/applications/${state.createdId}');
    // The packages of the association just picked come in under the list: bring them in view.
    if (state.options != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<IntakeBloc, IntakeState>(
    listener: _changed,
    listenWhen: (previous, next) =>
        previous.createdId != next.createdId || previous.options != next.options,
    builder: (context, state) {
      final directory = context.watch<AssociationDirectoryBloc>().state;
      final options = state.options;
      final busy = state.busy;
      final uncertain = state.uncertain;
      final locked = busy || uncertain || directory.loading;
      final error = state.failure == null ? null : workflowFailure(state.failure!);
      return Scaffold(
        appBar: AppBar(),
        bottomNavigationBar: options == null
            ? null
            : _CreateApplicationBar(busy: busy, uncertain: uncertain, selectedName: _selectedName),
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
              locked: locked,
              onSelect: _select,
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) ...[
              const SizedBox(height: 12),
              InlineAlert(tone: AlertTone.danger, message: error),
            ],
            if (options != null) ...[
              const SizedBox(height: 28),
              _IntakePackagesHeading(selectedName: _selectedName),
              const SizedBox(height: 6),
              Text(
                'Hiệp hội xem hồ sơ đã được Super Admin duyệt để chấp nhận gia nhập. Sau khi được '
                'chấp nhận, bạn chọn một gói và thanh toán.',
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (options.packages.isEmpty)
                Text('Hiệp hội chưa công bố gói hội viên.', style: AppTypography.caption),
              for (final package in options.packages) MembershipPackageOfferTile(package: package),
            ],
          ],
        ),
      );
    },
  );
}

class _IntakePackagesHeading extends StatelessWidget {
  const _IntakePackagesHeading({required this.selectedName});

  final String? selectedName;

  @override
  Widget build(BuildContext context) {
    return Text(
      selectedName == null ? 'Gói hội viên' : 'Gói hội viên của $selectedName',
      style: AppTypography.titleLarge.copyWith(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
    );
  }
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

class _CreateApplicationBar extends StatelessWidget {
  const _CreateApplicationBar({
    required this.busy,
    required this.uncertain,
    required this.selectedName,
  });

  final bool busy;
  final bool uncertain;
  final String? selectedName;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton(
          onPressed: busy || uncertain
              ? null
              : () => context.read<IntakeBloc>().add(const IntakeCreateRequested()),
          child: Text(
            selectedName == null ? 'Tạo yêu cầu gia nhập' : 'Tạo yêu cầu gia nhập $selectedName',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _AssociationSearchField extends StatelessWidget {
  const _AssociationSearchField({required this.search, required this.locked, required this.find});

  final TextEditingController search;
  final bool locked;
  final void Function() find;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: search,
      enabled: !locked,
      maxLength: 200,
      buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Tên hiệp hội',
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
      onSubmitted: (_) => find(),
    );
  }
}
