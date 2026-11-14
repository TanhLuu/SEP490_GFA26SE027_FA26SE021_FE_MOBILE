export '../widgets/company_view.dart';
export 'company_page_helpers.dart';
export 'company_profile_page.dart';
export '../widgets/company_group_label.dart';
export '../widgets/company_sign_out.dart';
export '../widgets/company_row.dart';
export '../widgets/company_section.dart';
export '../widgets/company_details.dart';
export '../widgets/public_company_preview.dart';
export '../widgets/company_card.dart';
export '../widgets/company_card_header.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/access_context.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/company_repository.dart';
import '../bloc/company_bloc.dart';
import '../bloc/verification_bloc.dart';
import '../../domain/verification_repository.dart';

import '../widgets/company_view.dart';

class CompanyPage extends StatelessWidget {
  const CompanyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final access = context.read<AuthBloc>().state.access;
    if (access is! ResolvedAccess ||
        access.role != SystemRole.businessOwner ||
        access.scopeType != 'COMPANY' ||
        access.scopeId == null) {
      return const Scaffold(body: Center(child: Text('Quyền chủ doanh nghiệp đang chờ xác minh.')));
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              CompanyBloc(context.read<CompanyRepository>(), access.scopeId!)
                ..add(CompanyLoadRequested()),
        ),
        BlocProvider(
          create: (_) =>
              VerificationBloc(context.read<VerificationRepository>(), access.scopeId!)
                ..add(VerificationLoadRequested()),
        ),
      ],
      child: const CompanyView(),
    );
  }
}
