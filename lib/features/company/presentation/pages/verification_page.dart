export 'verification_page_helpers.dart';
export '../widgets/verification_banner.dart';
export '../widgets/verification_view.dart';
export '../widgets/verification_case_card.dart';
export '../widgets/verification_case_card_content.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/access_context.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../../domain/company_repository.dart';
import '../../domain/verification_repository.dart';
import '../bloc/company_cubit.dart';
import '../bloc/verification_cubit.dart';

import '../widgets/verification_view.dart';

class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final access = context.read<AuthBloc>().state.access;
    if (access is! ResolvedAccess ||
        access.role != SystemRole.businessOwner ||
        access.scopeType != 'COMPANY' ||
        access.scopeId == null) {
      return const Scaffold(body: Center(child: Text('Quyền chủ doanh nghiệp đang chờ xác minh.')));
    }
    final companyId = access.scopeId!;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CompanyCubit(context.read<CompanyRepository>(), companyId)..load(),
        ),
        BlocProvider(
          create: (_) =>
              VerificationCubit(context.read<VerificationRepository>(), companyId)..load(),
        ),
      ],
      child: const VerificationView(),
    );
  }
}
