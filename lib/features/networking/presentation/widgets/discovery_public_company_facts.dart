import '../../../../core/bloc/load_bloc.dart';
import '../../../company/domain/company_profile_snapshot.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import '../../../company/domain/company_repository.dart';
import 'connection_invitation.dart';
import 'partner_company_details.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_models.dart';

/// Design D: the facts a business published about itself, as one grouped list.
class DiscoveryPublicCompanyFacts extends StatelessWidget {
  const DiscoveryPublicCompanyFacts({super.key, required this.company});
  final CompanyProfile company;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        CachedCompanyProfileBloc(context.read<CompanyRepository>(), company.companyId)
          ..add(LoadRequested()),
    child: BlocBuilder<CachedCompanyProfileBloc, LoadState<CompanyProfileSnapshot>>(
      builder: (context, snapshot) {
        if (snapshot.loading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: LinearProgressIndicator(),
          );
        }
        return PartnerCompanyDetails(
          company: company,
          profile: snapshot.data,
          failed: snapshot.failure != null,
          onRetry: () => context.read<LoadBloc<PartnerProfile>>().add(LoadRequested()),
        );
      },
    ),
  );
}
