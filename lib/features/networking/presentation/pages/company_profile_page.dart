import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

import '../networking_identity.dart';

import '../../../company/company_api.dart';
import '../widgets/discovery_company_profile_list.dart';

class CompanyProfilePage extends StatelessWidget {
  const CompanyProfilePage({super.key, required this.companyId, this.tenantId});
  final String? tenantId;
  final String companyId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    tenantId: tenantId,
    title: 'Hồ sơ doanh nghiệp',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) {
        PublicCompanyCache.forget(companyId); // read the published profile afresh on each visit
        return LoadBloc<CompanyProfile>(
          () => context.read<NetworkingRepository>().company(association.tenantId, companyId),
        )..add(LoadRequested());
      },
      child: BlocBuilder<LoadBloc<CompanyProfile>, LoadState<CompanyProfile>>(
        builder: (context, state) {
          final company = state.data;
          final own = ownCompanyId(context).toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: AppBar(),
            body: DiscoveryCompanyProfileList(
              company: company,
              companyId: companyId,
              own: own,
              state: state,
              association: association,
            ),
          );
        },
      ),
    ),
  );
}
