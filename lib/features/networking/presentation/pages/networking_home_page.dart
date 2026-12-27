import '../../../../core/widgets/app_ui.dart' show SegmentedChoice;
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../community/domain/community_models.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';

import '../bloc/market_counts_bloc.dart';
import '../widgets/discovery_market_search.dart';
import '../widgets/networking_tool_grid.dart';
import 'discovery_pages_helpers.dart';
import '../widgets/discovery_new_recommendations_badge.dart';
import '../widgets/market_post_card.dart';
part 'networking_home_body.dart';
part 'networking_home_sections.dart';

/// Why the whole market is closed to the company, when it is.
AppFailure? _blocked(LoadState<Object?> state) =>
    state.failure?.standing ?? false ? state.failure : null;

/// `/networking` (design D "Thị trường"): search, the B2B tools, then one list that
/// switches between suggestions and the newest buying or selling posts of the association.
class NetworkingHomePage extends StatelessWidget {
  const NetworkingHomePage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Thị trường',
    child: (context, association) {
      final repository = context.read<NetworkingRepository>();
      final tenantId = association.tenantId;
      return MultiBlocProvider(
        key: ValueKey(tenantId),
        providers: [
          BlocProvider(
            create: (_) => LoadBloc<CommunityPage<NeedRecommendationsSummary>>(
              () => repository.recommendationOverview(ownCompanyId(context), tenantId, 1),
            )..add(LoadRequested()),
          ),
          BlocProvider(create: (_) => MarketCountsBloc(repository, ownCompanyId(context))),
        ],
        child: Builder(
          builder: (context) {
            final blocked = _blocked(
              context.watch<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().state,
            );
            return Scaffold(
              appBar: businessAppBar(
                context,
                AppBar(
                  title: const Text('Thị trường'),
                  actions: [
                    if (blocked == null)
                      DHeaderPill(
                        label: 'Đăng',
                        onTap: () => context.push('$networkingMyPostsPath/new'),
                      ),
                  ],
                ),
              ),
              body: _NetworkingHomeBody(tenantId: tenantId, blocked: blocked),
            );
          },
        ),
      );
    },
  );
}
