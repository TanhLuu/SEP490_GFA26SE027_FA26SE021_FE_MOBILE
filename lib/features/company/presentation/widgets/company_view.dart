import '../../domain/company_record.dart';
import '../../domain/company_industry.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/payment/payment_api.dart' show paymentsPath;
import 'package:bizconnect_mobile/features/support/support_api.dart' show supportPath;

import '../../../../core/widgets/inline_alert.dart';

import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../bloc/company_bloc.dart';
import '../bloc/verification_bloc.dart';

import '../pages/verification_page.dart';

import '../company_routes.dart';

import 'company_standing.dart';

import '../../../../app/router/business_shell.dart';
import 'company_card.dart';
import '../pages/company_page_helpers.dart';
import 'company_row.dart';
import 'company_group_label.dart';
import 'company_sign_out.dart';
import '../../../../core/widgets/d/d_row_surface.dart';

class CompanyView extends StatelessWidget {
  const CompanyView({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<CompanyBloc, CompanyState>(
    builder: (context, state) {
      final bloc = context.read<CompanyBloc>();
      final company = state.profile?.company ?? const CompanyRecord();
      final industries = state.profile?.industries ?? const <CompanyIndustry>[];
      final owner = context.watch<AuthBloc>().state.account;
      return Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Doanh nghiệp'))),
        body: RefreshIndicator(
          // The verification banner has its own bloc: refresh it too, so a request the platform closed or
          // changed disappears without leaving the tab.
          onRefresh: () => Future.wait([
            bloc.ask(CompanyLoadRequested()),
            context.read<VerificationBloc>().ask(VerificationLoadRequested()),
          ]),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: () => bloc.add(CompanyLoadRequested()),
                ),
              if (state.suspended)
                InlineAlert(
                  tone: AlertTone.danger,
                  message: suspensionMessage(company.statusReason),
                ),
              if (state.profile != null) ...[
                CompanyCard(
                  company: company,
                  industries: industries,
                  ownerName: owner?.displayName,
                  ownerEmail: owner?.email,
                  suspended: state.suspended,
                ),
                BlocBuilder<VerificationBloc, VerificationState>(
                  builder: (context, verification) => VerificationBanner(
                    state: verification,
                    onOpen: () => companyOpenVerification(context),
                  ),
                ),
                const SizedBox(height: 10),
                DSheetGroup(
                  children: [
                    CompanyRow(
                      title: 'Hồ sơ doanh nghiệp',
                      onTap: () => companyOpenProfile(context),
                    ),
                    CompanyRow(
                      title: 'Hồ sơ đăng ký & giấy tờ',
                      onTap: () => context.push(businessRegistrationsPath),
                    ),
                    CompanyRow(
                      title: 'Xác minh & thay đổi thông tin',
                      last: true,
                      onTap: () => companyOpenVerification(context),
                    ),
                  ],
                ),
                const CompanyGroupLabel('Tài khoản'),
                DSheetGroup(
                  children: [
                    CompanyRow(
                      title: 'Hóa đơn và thanh toán',
                      onTap: () => context.push(paymentsPath),
                    ),
                    CompanyRow(
                      title: 'Tài khoản và bảo mật',
                      onTap: () => context.push(BusinessRoutePaths.account),
                    ),
                    CompanyRow(title: 'Hỗ trợ', last: true, onTap: () => context.push(supportPath)),
                  ],
                ),
                const SizedBox(height: 26),
                const CompanySignOut(),
              ],
              if (state.profile == null)
                TextButton(
                  onPressed: () => context.push(businessRegistrationsPath),
                  child: const Text('Hồ sơ đăng ký & giấy tờ'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
