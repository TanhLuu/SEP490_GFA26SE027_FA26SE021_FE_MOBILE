import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/bloc/load_bloc.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_repository.dart';

import '../networking_paths.dart';
import 'connect_request_card.dart';

/// Connect with a suggested partner (or continue an existing connection) and open its profile.
class SuggestionActions extends StatelessWidget {
  const SuggestionActions({super.key, required this.item, required this.tenantId});
  final RecommendedCompany item;
  final String tenantId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => LoadBloc<CompanyProfile>(
      () => context.read<NetworkingRepository>().company(tenantId, item.company.companyId),
    )..add(LoadRequested()),
    child: BlocBuilder<LoadBloc<CompanyProfile>, LoadState<CompanyProfile>>(
      builder: (context, state) {
        void reload() => context.read<LoadBloc<CompanyProfile>>().add(LoadRequested());
        final post = item.relatedPost;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.failure != null)
              FailureNotice(
                failure: state.failure!,
                message: networkingMessage(state.failure!),
                onRetry: reload,
              )
            else if (state.data == null)
              const LinearProgressIndicator()
            else
              ConnectRequestCard(
                connection: state.data!.connection,
                postTitle: post?.title,
                reload: reload,
                tenantId: tenantId,
                targetCompanyId: item.company.companyId,
                sourceType: post == null ? 'DIRECT' : 'BUSINESS_NEED',
                sourceRefId: post?.id,
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                await context.push(
                  networkingCompanyPath(item.company.companyId, tenantId: tenantId),
                );
                if (context.mounted) reload();
              },
              child: const Text('Xem doanh nghiệp'),
            ),
          ],
        );
      },
    ),
  );
}
