import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/business_shell.dart' show businessAppBar;
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../bloc/home_today_bloc.dart';
import '../pages/business_home_page_helpers.dart';
import '../../../../app/widgets/business_route_paths.dart';
import 'today_hero.dart';
import 'today_notices.dart';
import 'today_week.dart';

int _unread(HomeTodayState state) => state.notices.where((n) => n.unread).length;

/// "Hôm nay", the same for every association: the brand card with what needs the owner now, the
/// notices association admins sent, and the week with the chosen day's lines.
class BusinessHomeView extends StatelessWidget {
  const BusinessHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.account?.displayName);
    return BlocBuilder<HomeTodayBloc, HomeTodayState>(
      builder: (context, state) {
        final bloc = context.read<HomeTodayBloc>();
        final now = DateTime.now();
        return Scaffold(
          appBar: businessAppBar(context, AppBar(title: const Text('Hôm nay'))),
          body: RefreshIndicator(
            onRefresh: () => bloc.ask(HomeTodayLoadRequested(force: true)),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, AppSpacing.s8),
              children: [
                Text(
                  '${businessHomeWeekdays[now.weekday - 1]}, ${now.day} THÁNG ${now.month}',
                  style: AppTypography.eyebrow,
                ),
                const SizedBox(height: 12),
                const CompanySuspensionNotice(),
                if (state.failure != null)
                  RecordError(
                    failure: state.failure!,
                    reload: () => bloc.add(HomeTodayLoadRequested(force: true)),
                    message: workflowFailure(state.failure!),
                  ),
                if (state.loaded && state.memberships.isEmpty) const _NoMembershipPanel(),
                if (state.loading && !state.loadedOnce)
                  const _HeroPlaceholder()
                else if (state.loadedOnce)
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: TodayHero(
                      name: name,
                      actions: state.plan.actions,
                      incomplete: state.incomplete || state.failure != null,
                      onReload: () => bloc.add(HomeTodayLoadRequested(force: true)),
                    ),
                  ),
                if (state.loadedOnce && state.memberships.any((m) => m.status == 'ACTIVE')) ...[
                  const SizedBox(height: 26),
                  SectionTitle(
                    _unread(state) == 0
                        ? 'Thông báo từ hiệp hội'
                        : 'Thông báo từ hiệp hội (${_unread(state)})',
                    trailing: TextButton(
                      onPressed: () => context.push(BusinessRoutePaths.homeNotices),
                      child: const Text('Xem tất cả'),
                    ),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 100),
                    child: TodayNotices(
                      notices: state.notices,
                      incomplete: state.noticesIncomplete || state.failure != null,
                    ),
                  ),
                ],
                if (state.loadedOnce) ...[
                  const SizedBox(height: 26),
                  const SectionTitle('Tuần này'),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    // Reloading keeps the day the owner picked; a new day starts over.
                    child: TodayWeek(key: ValueKey(state.plan.today), plan: state.plan),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The hero's place while the day loads, so the page does not jump.
class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
}

class _NoMembershipPanel extends StatelessWidget {
  const _NoMembershipPanel();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: AppPanel(
      children: [
        EmptyBlock(
          icon: Icons.groups_outlined,
          title: 'Chưa tham gia hiệp hội nào',
          message: 'Tìm hiệp hội phù hợp và gửi yêu cầu gia nhập.',
          action: FilledButton(
            onPressed: () => context.push(intakePath),
            child: const Text('Tìm hiệp hội để tham gia'),
          ),
        ),
      ],
    ),
  );
}
