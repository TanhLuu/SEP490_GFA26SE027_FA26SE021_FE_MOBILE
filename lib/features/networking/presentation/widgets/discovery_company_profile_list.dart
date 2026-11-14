import '../../../community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'company_business_posts.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../pages/discovery_pages_helpers.dart';
import 'existing_connection_button.dart';
import 'connect_request_card.dart';
import 'discovery_public_company_facts.dart';

class DiscoveryCompanyProfileList extends StatelessWidget {
  const DiscoveryCompanyProfileList({
    super.key,
    required this.company,
    required this.companyId,
    required this.own,
    required this.state,
    required this.association,
  });

  final CompanyProfile? company;
  final String companyId;
  final bool own;

  final LoadState<CompanyProfile> state;

  final CommunityAssociation association;

  @override
  Widget build(BuildContext context) {
    final company = this.company;
    final companyId = this.companyId;
    final own = this.own;
    final state = this.state;
    final association = this.association;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (state.loading) const LinearProgressIndicator(),
        if (state.failure != null)
          FailureNotice(
            failure: state.failure!,
            message: networkingMessage(
              state.failure!,
              const CommunityCopy(
                notFound: 'Hồ sơ không hiển thị với doanh nghiệp trong hiệp hội này.',
              ),
            ),
            onRetry: context.read<LoadCubit<CompanyProfile>>().load,
          ),
        if (company != null) ...[
          // Design D: who it is, the way to connect or talk, then what it does.
          Row(
            children: [
              CompanyAvatar(companyId: companyId, name: company.displayName, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.displayName,
                      style: AppTypography.brandTitle.copyWith(
                        fontSize: 24,
                        height: 30 / 24,
                        letterSpacing: -.5,
                      ),
                    ),
                    if (company.industries.isNotEmpty)
                      Text(
                        company.industries.join(' · '),
                        style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!own && company.connection != null && !reconnectable(company.connection!.status))
            ExistingConnectionButton(connection: company.connection!)
          else if (!own)
            ConnectRequestCard(
              tenantId: association.tenantId,
              targetCompanyId: company.companyId,
              sourceType: 'DIRECT',
            ),
          DiscoveryPublicCompanyFacts(company: company),
          CompanyBusinessPosts(
            key: ValueKey('posts:${association.tenantId}:$companyId'),
            companyId: companyId,
            tenantId: association.tenantId,
          ),
        ],
      ],
    );
  }
}
