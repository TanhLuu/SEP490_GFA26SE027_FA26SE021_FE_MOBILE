import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/widgets/d_list.dart';
import '../../domain/networking_repository.dart';

import '../networking_identity.dart';

import '../../../company/company_api.dart';
import '../widgets/connection_invitation.dart';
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
        return LoadBloc<PartnerProfile>(
          // Opened from a partner or a conversation, no association is given: use the one that
          // shows this company.
          () => tenantId == null
              ? findPartner(context, companyId: companyId, tenantId: association.tenantId)
              : context
                    .read<NetworkingRepository>()
                    .company(association.tenantId, companyId)
                    .then((company) => (company: company, tenantId: association.tenantId)),
        )..add(LoadRequested());
      },
      child: BlocBuilder<LoadBloc<PartnerProfile>, LoadState<PartnerProfile>>(
        builder: (context, state) {
          final own = ownCompanyId(context).toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: dLargeTitleBar('Hồ sơ doanh nghiệp'),
            body: DiscoveryCompanyProfileList(
              company: state.data?.company,
              companyId: companyId,
              own: own,
              state: state,
              tenantId: state.data?.tenantId ?? association.tenantId,
            ),
          );
        },
      ),
    ),
  );
}
