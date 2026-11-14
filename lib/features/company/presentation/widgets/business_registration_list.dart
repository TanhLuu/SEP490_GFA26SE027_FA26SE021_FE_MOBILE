import 'package:flutter/material.dart';
import '../../domain/registration_record.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/utils/date_format.dart' show displayValue;
import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/account/account_api.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../../domain/company_repository.dart';
import '../registration_approval_progress.dart';
import '../bloc/business_registration_cubit.dart';

import '../company_routes.dart';

class BusinessRegistrationRegistrationList extends StatelessWidget {
  const BusinessRegistrationRegistrationList({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<RegistrationListCubit, RegistrationListState>(
    builder: (context, state) {
      final cubit = context.read<RegistrationListCubit>();
      final verified = context.select(
        (AuthBloc bloc) => bloc.state.account?.emailVerifiedAt != null,
      );
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Tài khoản của tôi',
              onPressed: () => context.push(AccountRoutePaths.account),
              icon: const Icon(Icons.person_outline),
            ),
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: _BusinessRegistrationRegistrationListDetails(
          cubit: cubit,
          verified: verified,
          state: state,
        ),
      );
    },
  );
}

class _BusinessRegistrationRegistrationListDetails extends StatelessWidget {
  const _BusinessRegistrationRegistrationListDetails({
    required this.cubit,
    required this.verified,
    required this.state,
  });

  final RegistrationListCubit cubit;
  final bool verified;

  final RegistrationListState state;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final cubit = this.cubit;
    final verified = this.verified;
    final state = this.state;
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const DLargeTitle('Hồ sơ doanh nghiệp'),
          Text(
            'Nộp hồ sơ để Super Admin xét duyệt. Sau khi được duyệt, doanh nghiệp có thể xin gia nhập nhiều hiệp hội.',
            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          if (!verified) ...[
            const Text('Xác minh email tài khoản trước khi tạo hồ sơ.'),
            TextButton(
              onPressed: () => context.push(
                AuthRoutePaths.verifyEmail,
                extra: context.read<AuthBloc>().state.account?.email,
              ),
              child: const Text('Xác minh email'),
            ),
          ],
          if (state.total == 1 &&
              state.items.length == 1 &&
              const ['SUBMITTED', 'APPROVED'].contains(state.items.first.status))
            RegistrationApprovalProgress(
              status: state.items.first.status,
              companyId: state.items.first.companyId,
              repository: context.read<CompanyRepository>(),
              busy: state.loading,
              reload: () => cubit.load(),
            ),
          if (state.page > 0 && state.total == 0 && state.items.isEmpty && state.failure == null)
            FilledButton(
              onPressed: verified && !state.loading
                  ? () async {
                      await context.push('$businessRegistrationsPath/new');
                      if (context.mounted) await cubit.load();
                    }
                  : null,
              child: const Text('Tạo hồ sơ doanh nghiệp'),
            ),
          if (state.loading) const LinearProgressIndicator(),
          if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
          if (!state.loading && state.items.isEmpty && state.failure == null)
            const Text('Bạn chưa có hồ sơ doanh nghiệp.'),
          for (final (index, item) in state.items.indexed)
            _BusinessRegistrationRegistrationListContent(item: item, index: index, state: state),
          if (state.page * 20 < state.total)
            OutlinedButton(
              onPressed: state.loading ? null : () => cubit.load(more: true),
              child: const Text('Xem thêm'),
            ),
        ],
      ),
    );
  }
}

class _BusinessRegistrationRegistrationListContent extends StatelessWidget {
  const _BusinessRegistrationRegistrationListContent({
    required this.item,
    required this.index,
    required this.state,
  });

  final RegistrationRecord item;
  final int index;

  final RegistrationListState state;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final index = this.index;
    final state = this.state;
    return DListRow(
      title: item.displayName,
      lead: statusLabel(item.status),
      leadColor: dStatusColor(item.status),
      subtitle: [
        item.legalName,
        if (item.taxId.isNotEmpty) 'MST ${item.taxId}',
        if (item.submittedAt.isNotEmpty) 'nộp ${displayValue(item.submittedAt)}',
        if (item.decisionReason.isNotEmpty) 'Lý do: ${item.decisionReason}',
      ].where((part) => part.isNotEmpty).join(' · '),
      last: index == state.items.length - 1,
      onTap: () => context.push('$businessRegistrationsPath/${item.registrationId}'),
    );
  }
}
