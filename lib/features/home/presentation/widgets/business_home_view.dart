import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/widgets/header_frame.dart';
import '../../../../core/widgets/auth_backdrop.dart' show AppearanceToggle;
import '../../../../core/widgets/record_widgets.dart';
import '../../../notification/presentation/notification_pages.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../bloc/home_today_bloc.dart';
import '../pages/business_home_page_helpers.dart';
import '../../../../app/widgets/business_route_paths.dart';
import 'today_hero.dart';
import 'today_member_cards.dart';
import 'today_notices.dart';
import 'today_week.dart';

int _unread(HomeTodayState state) => state.notices.where((n) => n.unread).length;

/// "Hôm nay", the same for every association: the serif greeting, the membership cards, the
/// shortcuts and what waits as a statement, the notices association admins sent, and the week.
class BusinessHomeView extends StatelessWidget {
  const BusinessHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.account?.displayName);
    return BlocBuilder<HomeTodayBloc, HomeTodayState>(
      builder: (context, state) {
        final bloc = context.read<HomeTodayBloc>();
        final now = DateTime.now();
        final narrow = MediaQuery.sizeOf(context).width < 360;
        final active = state.memberships.where((m) => m.status == 'ACTIVE').toList();
        void reload() => bloc.add(HomeTodayLoadRequested(force: true));
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: () => bloc.ask(HomeTodayLoadRequested(force: true)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, AppSpacing.s8),
                  children: [
                    const CompanySuspensionNotice(),
                    if (state.failure != null)
                      RecordError(
                        failure: state.failure!,
                        reload: reload,
                        message: workflowFailure(state.failure!),
                      ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 60),
                      child: TodayHero(
                        name: name,
                        actions: state.plan.actions,
                        loading: state.loading && !state.loadedOnce,
                        date:
                            '${businessHomeWeekdays[now.weekday - 1]}, ${now.day} THÁNG ${now.month}',
                        trailing: [
                          // Very narrow screens keep the room for the bell (the choice stays in
                          // Tài khoản).
                          if (!narrow) const HeaderFrame(size: 44, child: AppearanceToggle()),
                          const HeaderFrame(size: 44, child: NotificationBellButton()),
                        ],
                        cards: state.loaded && state.memberships.isEmpty
                            ? const _NoMembershipPanel()
                            : active.isEmpty
                            ? null
                            : TodayMemberCards(memberships: active, onReturn: reload),
                      ),
                    ),
                    if (state.loaded && active.isNotEmpty) ...[
                      const SizedBox(height: 30),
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
                        child: TodayNotices(notices: state.notices, onOpened: reload),
                      ),
                    ],
                    const SizedBox(height: 30),
                    const SectionTitle('Tuần này'),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 140),
                      child: TodayWeek(key: ValueKey(state.plan), plan: state.plan),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NoMembershipPanel extends StatelessWidget {
  const _NoMembershipPanel();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.zero,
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
