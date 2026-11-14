import '../../../../core/bloc/load_bloc.dart';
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

import '../widgets/discovery_market_search.dart';
import '../widgets/networking_tool_grid.dart';
import 'discovery_pages_helpers.dart';
import '../widgets/discovery_partner_card.dart';
import '../widgets/discovery_latest_row.dart';
part 'networking_home_body.dart';
part 'networking_home_feed.dart';
part 'networking_home_sections.dart';
part 'partner_carousel.dart';

/// `/networking` (design D "Thị trường"): a way into the posts, the partners the AI suggests for
/// the Company's own posts, the newest posts, then every B2B tool of the selected association.
class NetworkingHomePage extends StatelessWidget {
  const NetworkingHomePage({super.key});

  // Every B2B tool, in a grid under the search line (short labels; the page names them fully).
  static const _tools = [
    (path: networkingRecommendationsPath, title: 'Đối tác AI', icon: Icons.auto_awesome_outlined),
    (path: networkingConnectionsPath, title: 'Kết nối', icon: Icons.handshake_outlined),
    (path: networkingMeetingsPath, title: 'Lịch hẹn', icon: Icons.event_available_outlined),
    (path: '/networking/ai-assistant', title: 'Trợ lý AI', icon: Icons.chat_bubble_outline),
    (path: networkingMyPostsPath, title: 'Bài của tôi', icon: Icons.inventory_2_outlined),
    (path: networkingRecommendedPostsPath, title: 'Bài phù hợp', icon: Icons.fact_check_outlined),
    (path: networkingIntroductionsPath, title: 'Giới thiệu', icon: Icons.connect_without_contact),
  ];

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
          BlocProvider(
            create: (_) =>
                LoadBloc<CommunityPage<BusinessNeed>>(() => repository.needs(tenantId, 1, ''))
                  ..add(LoadRequested()),
          ),
        ],
        child: Scaffold(
          appBar: businessAppBar(
            context,
            AppBar(
              title: const Text('Thị trường'),
              actions: [
                DHeaderPill(label: 'Đăng', onTap: () => context.push('$networkingMyPostsPath/new')),
              ],
            ),
          ),
          body: _NetworkingHomeBody(tools: _tools, tenantId: tenantId),
        ),
      );
    },
  );
}
